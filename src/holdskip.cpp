// Puente minimo entre Lua (UE4SS) y la funcion "SkipSequence" que el propio juego ya incluye.
// - No toca archivos del juego, partidas guardadas ni red: solo la memoria de este proceso.
// - Todo se busca por firma. Si una firma no aparece exactamente una vez, no hace nada.
//
// Se carga con package.loadlib. Para no depender de la API de Lua solo usa el valor de
// retorno: 1 = devuelve a Lua su ultimo argumento (se le pasa true), 0 = devuelve nil.
#include <windows.h>
#include <cstdint>
#include <cstring>

namespace {
using u8 = uint8_t;

u8**  g_engine = nullptr;               // puntero global al motor de historia (D9 StoryTeller)
void (*g_skipSequence)(void*) = nullptr;

template <class T> T& at(void* p, size_t off) { return *reinterpret_cast<T*>(static_cast<u8*>(p) + off); }
u8* rip(u8* disp) { return disp + 4 + *reinterpret_cast<int32_t*>(disp); }

// Busca un patron ("48 8B ?? ...") en .text; devuelve null si no es unico.
u8* find(const char* pattern) {
    int pat[96], n = 0;
    for (const char* p = pattern; *p;) {
        if (*p == ' ') { ++p; continue; }
        auto hex = [](char c) { return c <= '9' ? c - '0' : c - 'A' + 10; };
        pat[n++] = *p == '?' ? -1 : hex(p[0]) * 16 + hex(p[1]);
        p += 2;
    }
    u8* base = reinterpret_cast<u8*>(GetModuleHandleW(nullptr));
    auto nt = reinterpret_cast<IMAGE_NT_HEADERS*>(base + reinterpret_cast<IMAGE_DOS_HEADER*>(base)->e_lfanew);
    auto sec = IMAGE_FIRST_SECTION(nt);
    u8* hit = nullptr;
    for (int s = 0; s < nt->FileHeader.NumberOfSections; ++s, ++sec) {
        if (memcmp(sec->Name, ".text", 6)) continue;
        u8 *b = base + sec->VirtualAddress, *e = b + sec->Misc.VirtualSize - n;
        for (u8* p = b; (p = static_cast<u8*>(memchr(p, pat[0], e - p))) != nullptr; ++p) {
            int i = 1;
            while (i < n && (pat[i] < 0 || p[i] == pat[i])) ++i;
            if (i < n) continue;
            if (hit) return nullptr;
            hit = p;
        }
    }
    return hit;
}

bool init() {
    if (g_skipSequence) return true;
    u8* skip = find("40 57 48 81 EC D0 00 00 00 48 8B 05 ?? ?? ?? ?? 48 33 C4 48 89 84 24 90 00 00 00 48 8B F9 "
                    "E8 ?? ?? ?? ?? 84 C0 0F 84 ?? ?? ?? ?? 48 8B 0D ?? ?? ?? ?? 48 8B 49 58 E8");
    // CanSkip: ... cmp dword [rdx+118h],2 / jne no  (?? ?? = el jne, o 90 90 si el mod se recarga)
    u8* gate = find("48 8B 91 70 01 00 00 48 85 D2 74 14 83 BA 18 01 00 00 02 ?? ?? 84 C0 74 07 B0 01 48 83 C4 28 C3");
    // Tecla nativa: cmp byte [D9.SequenceSkipEnabled],0 / ... / call SkipSequence
    u8* key = find("80 3D ?? ?? ?? ?? 00 74 09 48 8B 49 38 E8 ?? ?? ?? ??");
    if (!skip || !gate || !key || rip(key + 14) != skip) return false;

    // El juego solo permite saltar en un modo concreto (==2): se omite SOLO esa condicion.
    // El resto de comprobaciones (escena saltable, sin pausa...) siguen siendo las suyas.
    u8* jne = gate + 19;
    if (*reinterpret_cast<uint16_t*>(jne) != 0x0B75 && *reinterpret_cast<uint16_t*>(jne) != 0x9090) return false;
    DWORD old;
    if (!VirtualProtect(jne, 2, PAGE_EXECUTE_READWRITE, &old)) return false;
    jne[0] = jne[1] = 0x90;
    VirtualProtect(jne, 2, old, &old);
    FlushInstructionCache(GetCurrentProcess(), jne, 2);

    // Apaga la pulsacion corta nativa: una pulsacion accidental no debe saltar nada.
    *(rip(key + 2) + 1) = 0;

    g_engine = reinterpret_cast<u8**>(rip(skip + 46));
    g_skipSequence = reinterpret_cast<void (*)(void*)>(skip);
    return true;
}

// Mismas condiciones que usa el juego, para saber cuando mostrar el aviso.
bool canSkip() {
    if (!g_skipSequence) return false;
    __try {
        u8* eng = *g_engine;
        if (!eng) return false;
        u8 *timelines = at<u8*>(eng, 0x38), *clock = at<u8*>(eng, 0x40), *graph = at<u8*>(eng, 0x58);
        if (!timelines || !clock || !graph || at<u8>(graph, 0xC8)) return false;     // ya saltando
        u8* st = at<u8*>(clock, 0x38);
        if (!st || at<int>(st, 4) != 0) return false;                                // en pausa
        u8* p = at<u8*>(graph, 0x90);
        if (!p || !(p = at<u8*>(p, 0xD8)) || !(p = at<u8*>(p, 0x98))) return false;  // nodo actual
        auto nodeCanSkip = reinterpret_cast<bool (*)(void*)>(at<void*>(at<void*>(p, 0), 0x188));
        if (!nodeCanSkip(p)) return false;

        u8 **b = at<u8**>(timelines, 0x38), **e = at<u8**>(timelines, 0x40);
        if (b == e || !*b) return false;
        u8 *tl = *b, *seq = at<u8*>(tl, 0x10);
        if (!seq || at<unsigned>(tl, 0x0C) > 1) return false;                        // bucle: espera al jugador
        float end = at<float>(seq, 0x320), a = at<float>(seq, 0x328), c = at<float>(seq, 0x330);
        if (a > 0 && a < end) end = a;
        if (c > 0 && c < end) end = c;
        return end - at<float>(tl, 0) > 1.0f;
    } __except (EXCEPTION_EXECUTE_HANDLER) { return false; }
}

bool doSkip() {
    if (!canSkip()) return false;
    g_skipSequence(at<void*>(*g_engine, 0x38));
    return true;
}
}  // namespace

extern "C" {
__declspec(dllexport) int hs_init(void*) { return init(); }
__declspec(dllexport) int hs_can(void*)  { return canSkip(); }
__declspec(dllexport) int hs_skip(void*) { return doSkip(); }
}

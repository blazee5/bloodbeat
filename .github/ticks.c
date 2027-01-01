#include "../host/host_pc.c"

int main(void) {
    struct { const char *name; uint32_t times, most, sync; } all[] = { { "VSync", 1, 0, 1 }, { "VSync, VRR", 1, 0, 2 }, { "refresh rate", 1, 0, 0 }, { "2x", 2, 0, 0 }, { "4x", 4, 0, 0 }, { "8x", 8, 0, 0 }, { "144", 0, 144, 0 }, { "1000", 0, 1000, 0 }, { "3000", 0, 3000, 0 }, { "unlimited", 0, 10000, 0 } };
    int off = 0;
    if (!bc_open(900, 600)) return 1;
    for (double end = bc_now() + 1.0; bc_now() < end;) if (bc_wait() & TICKED) SDL_GL_SwapWindow(g.window);
    for (size_t i = 0; i < sizeof all / sizeof *all; i++) {
        bc_frames(all[i].times, all[i].most, all[i].sync);
        bool held = SDL_GetWindowFlags(g.window) & SDL_WINDOW_INPUT_FOCUS;
        double aim = bc_hertz(), from = bc_now(), last = from, longest = 0.0;
        int n = 0;
        while (bc_now() - from < 2.0) {
            if (!(bc_wait() & TICKED)) continue;
            if (g.sync) SDL_GL_SwapWindow(g.window);
            double now = bc_now();
            longest = MAX(longest, now - last);
            last = now;
            n++;
        }
        double got = n / (last - from);
        bool good = got > aim * 0.8 && got < aim * 1.15;
        off += !good;
        printf("%-13s aim %7.1f  got %7.1f  longest %5.2f ms%s%s%s\n", all[i].name, aim, got, longest * 1e3, g.sync ? "  synced" : "", held ? "" : "  no focus", good ? "" : "  OFF");
        fflush(stdout);
    }
    return off > 0;
}

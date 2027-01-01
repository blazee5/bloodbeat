#include <stddef.h>
#include <stdint.h>
#include <string.h>
#ifdef _WIN32
#include <windows.h>
#else
#include <errno.h>
#include <fcntl.h>
#include <sys/socket.h>
#include <sys/un.h>
#include <unistd.h>
#endif

static const int64_t NO_PIPE = -1, SHUT = -1;

int64_t bc_pipe_open(const uint8_t *path, size_t len) {
#ifdef _WIN32
    wchar_t name[256];
    int n = MultiByteToWideChar(CP_UTF8, 0, (const char *)path, (int)len, name, 255);
    if (n <= 0) return NO_PIPE;
    name[n] = 0;
    HANDLE pipe = CreateFileW(name, GENERIC_READ | GENERIC_WRITE, 0, NULL, OPEN_EXISTING, 0, NULL);
    return pipe == INVALID_HANDLE_VALUE ? NO_PIPE : (int64_t)(intptr_t)pipe;
#else
    struct sockaddr_un at = { .sun_family = AF_UNIX };
    if (len >= sizeof at.sun_path) return NO_PIPE;
    memcpy(at.sun_path, path, len);
    int pipe = socket(AF_UNIX, SOCK_STREAM, 0);
    if (pipe < 0) return NO_PIPE;
    fcntl(pipe, F_SETFD, FD_CLOEXEC);
    fcntl(pipe, F_SETFL, O_NONBLOCK);
#ifdef __APPLE__
    setsockopt(pipe, SOL_SOCKET, SO_NOSIGPIPE, &(int){ 1 }, sizeof(int));
#endif
    if (connect(pipe, (const struct sockaddr *)&at, sizeof at) == 0) return pipe;
    close(pipe);
    return NO_PIPE;
#endif
}

uint32_t bc_pipe_write(int64_t pipe, const uint8_t *data, size_t len) {
#ifdef _WIN32
    DWORD sent = 0;
    return WriteFile((HANDLE)(intptr_t)pipe, data, (DWORD)len, &sent, NULL) && sent == len;
#elif defined __APPLE__
    return send((int)pipe, data, len, 0) == (ssize_t)len;
#else
    return send((int)pipe, data, len, MSG_NOSIGNAL) == (ssize_t)len;
#endif
}

int64_t bc_pipe_read(int64_t pipe, uint8_t *out, size_t len) {
#ifdef _WIN32
    DWORD ready = 0, got = 0;
    if (!PeekNamedPipe((HANDLE)(intptr_t)pipe, NULL, 0, NULL, &ready, NULL)) return SHUT;
    if (ready == 0) return 0;
    return ReadFile((HANDLE)(intptr_t)pipe, out, ready < len ? ready : (DWORD)len, &got, NULL) ? got : SHUT;
#else
    ssize_t got = recv((int)pipe, out, len, 0);
    if (got > 0) return got;
    return got < 0 && (errno == EAGAIN || errno == EWOULDBLOCK || errno == EINTR) ? 0 : SHUT;
#endif
}

void bc_pipe_close(int64_t pipe) {
#ifdef _WIN32
    CloseHandle((HANDLE)(intptr_t)pipe);
#else
    close((int)pipe);
#endif
}

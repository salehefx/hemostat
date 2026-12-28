#include <windows.h>
#include <shellapi.h>
#include <stdint.h>

// Both helpers move the process working directory so bundled relative paths
// ("engine\bin\...", "assets\logo.png") resolve no matter where the app or worker
// was launched from (shortcut, Run dialog, foreign "Start in", tests).

static int32_t hemostat_module_path(wchar_t *wbuf, DWORD cap, DWORD *out_len) {
    DWORD n = GetModuleFileNameW(NULL, wbuf, cap);
    if (n == 0u || n >= cap) return -1;
    *out_len = n;
    return 0;
}

// Strips the file name, keeping the trailing separator for drive roots ("C:\").
static DWORD hemostat_dir_len(const wchar_t *wbuf, DWORD n) {
    DWORD i = n;
    while (i > 0u && wbuf[i - 1u] != L'\\' && wbuf[i - 1u] != L'/') i--;
    return i;
}

int32_t hemostat_enter_exe_dir(void) {
    static wchar_t wbuf[32768];
    DWORD n = 0u;
    if (hemostat_module_path(wbuf, 32768u, &n) != 0) return -1;
    DWORD i = hemostat_dir_len(wbuf, n);
    if (i == 0u) return -1;
    if (i == 3u && wbuf[1] == L':') {
        wbuf[i] = L'\0';            // "C:\hemostat.exe" -> "C:\"
    } else {
        wbuf[i - 1u] = L'\0';       // "D:\app\hemostat.exe" -> "D:\app"
    }
    return SetCurrentDirectoryW(wbuf) ? 0 : -1;
}

// For hemostat_worker.exe living in <app>\engine\bin: switches to <app>. If the binary is
// not inside an "engine\bin" folder the working directory is left untouched.
int32_t hemostat_enter_worker_root(void) {
    static wchar_t wbuf[32768];
    DWORD n = 0u;
    if (hemostat_module_path(wbuf, 32768u, &n) != 0) return -1;
    DWORD dir_end = hemostat_dir_len(wbuf, n);
    if (dir_end == 0u) return -1;
    if (dir_end == 3u && wbuf[1] == L':') {
        wbuf[dir_end] = L'\0';
    } else {
        wbuf[dir_end - 1u] = L'\0';
    }
    // wbuf now ends with "...\engine\bin" (engine\bin cannot be a drive root).
    DWORD len = 0u;
    while (wbuf[len] != L'\0') len++;
    while (len > 3u && (wbuf[len - 1u] == L'\\' || wbuf[len - 1u] == L'/')) {
        wbuf[len - 1u] = L'\0';
        len--;
    }
    DWORD s1 = len;
    while (s1 > 0u && wbuf[s1 - 1u] != L'\\' && wbuf[s1 - 1u] != L'/') s1--;
    if (len - s1 != 3u) return -1;
    wchar_t b0 = wbuf[s1], b1 = wbuf[s1 + 1u], b2 = wbuf[s1 + 2u];
    if ((b0 != L'b' && b0 != L'B') || (b1 != L'i' && b1 != L'I') || (b2 != L'n' && b2 != L'N')) return -1;
    if (s1 < 2u) return -1;
    wbuf[s1 - 1u] = L'\0';
    len = s1 - 1u;
    DWORD s2 = len;
    while (s2 > 0u && wbuf[s2 - 1u] != L'\\' && wbuf[s2 - 1u] != L'/') s2--;
    if (len - s2 != 6u) return -1;
    const wchar_t *engine = L"engine";
    for (DWORD k = 0u; k < 6u; k++) {
        wchar_t c = wbuf[s2 + k];
        if (c >= L'A' && c <= L'Z') c = (wchar_t)(c + 32);
        if (c != engine[k]) return -1;
    }
    if (s2 < 3u) return -1;
    if (s2 == 3u && wbuf[1] == L':') {
        wbuf[s2] = L'\0';           // keep "C:\"
    } else {
        wbuf[s2 - 1u] = L'\0';      // drop the separator before "engine"
    }
    return SetCurrentDirectoryW(wbuf) ? 0 : -1;
}

// Opens a folder in Explorer. `path` is UTF-8 without a NUL terminator (Blood slice).
// Returns 0 on success, -1 on failure. ShellExecuteW returns an HINSTANCE > 32 on success.
int32_t hemostat_open_folder(const uint8_t *path, uint64_t len) {
    static wchar_t wbuf[32768];
    if (path == NULL || len == 0u || len > 32767u) return -1;
    int wlen = MultiByteToWideChar(CP_UTF8, 0, (const char *)path, (int)len, wbuf, 32767);
    if (wlen <= 0) return -1;
    wbuf[wlen] = L'\0';
    HINSTANCE res = ShellExecuteW(NULL, L"open", wbuf, NULL, NULL, SW_SHOWNORMAL);
    return ((INT_PTR)res > 32) ? 0 : -1;
}

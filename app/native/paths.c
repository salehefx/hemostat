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

// ---- Drag-and-drop file target -----------------------------------------------------------
// pkg/ui's Windows shell does not deliver OS file drops, so Hemostat subclasses its own
// top-level window (found by process + title) and collects dropped paths into a static
// newline-separated UTF-8 buffer. The subclass proc and the Blood poller both run on the
// UI thread (window messages), so the buffer needs no lock. Returns 0 on success.

static WNDPROC hemostat_old_wndproc = NULL;
static char hemostat_drop_buf[1u << 20];
static uint64_t hemostat_drop_len = 0u;

static LRESULT CALLBACK hemostat_drop_wndproc(HWND hwnd, UINT msg, WPARAM wparam, LPARAM lparam) {
    if (msg == WM_DROPFILES) {
        HDROP hdrop = (HDROP)wparam;
        static wchar_t wpath[32768];
        static char upath[98304];
        UINT count = DragQueryFileW(hdrop, 0xFFFFFFFFu, NULL, 0u);
        UINT i = 0u;
        while (i < count) {
            UINT wlen = DragQueryFileW(hdrop, i, wpath, 32768u);
            if (wlen > 0u && wlen < 32768u) {
                int ulen = WideCharToMultiByte(CP_UTF8, 0, wpath, (int)wlen, upath, (int)sizeof(upath) - 1, NULL, NULL);
                if (ulen > 0) {
                    uint64_t need = (uint64_t)ulen + 1u; // bytes + newline separator
                    if (hemostat_drop_len + need < sizeof(hemostat_drop_buf)) {
                        memcpy(hemostat_drop_buf + hemostat_drop_len, upath, (size_t)ulen);
                        hemostat_drop_len += (uint64_t)ulen;
                        hemostat_drop_buf[hemostat_drop_len] = '\n';
                        hemostat_drop_len += 1u;
                    }
                }
            }
            i += 1u;
        }
        DragFinish(hdrop);
        // Wake the Blood side: synthetic click in the gap between the queue panel and the
        // fixed-width (336pt) settings panel, which the root view maps to a poll-once
        // message. Children handle their own clicks first, so this never steals a click.
        RECT rc;
        if (GetClientRect(hwnd, &rc) && rc.right > 32 && rc.bottom > 32) {
            UINT dpi = GetDpiForWindow(hwnd);
            if (dpi == 0u) dpi = 96u;
            // gap center x = client width - right pad (24pt) - settings (336pt) - half gap (8pt)
            LONG gap_x = rc.right - (LONG)(368u * dpi / 96u);
            LONG y = rc.bottom / 2;
            if (gap_x > 4 && y > 4) {
                LPARAM pt = MAKELPARAM(gap_x, y);
                PostMessageW(hwnd, WM_LBUTTONDOWN, MK_LBUTTON, pt);
                PostMessageW(hwnd, WM_LBUTTONUP, 0, pt);
            }
        }
        return 0;
    }
    return CallWindowProcW(hemostat_old_wndproc, hwnd, msg, wparam, lparam);
}

struct hemostat_find_ctx {
    DWORD pid;
    HWND found;
};

static BOOL CALLBACK hemostat_find_window(HWND hwnd, LPARAM lp) {
    struct hemostat_find_ctx *ctx = (struct hemostat_find_ctx *)lp;
    DWORD pid = 0u;
    (void)GetWindowThreadProcessId(hwnd, &pid);
    if (pid != ctx->pid) return TRUE;
    wchar_t title[64];
    int n = GetWindowTextW(hwnd, title, 64);
    if (n == 8 && title[0] == L'H' && title[1] == L'e' && title[2] == L'm' && title[3] == L'o'
        && title[4] == L's' && title[5] == L't' && title[6] == L'a' && title[7] == L't') {
        ctx->found = hwnd;
        return FALSE;
    }
    return TRUE;
}

int32_t hemostat_install_drop_target(void) {
    if (hemostat_old_wndproc != NULL) return 0; // already installed
    struct hemostat_find_ctx ctx;
    ctx.pid = GetCurrentProcessId();
    ctx.found = NULL;
    if (!EnumWindows(hemostat_find_window, (LPARAM)&ctx) && ctx.found == NULL) return -1;
    if (ctx.found == NULL) return -1;
    DragAcceptFiles(ctx.found, TRUE);
    hemostat_old_wndproc = (WNDPROC)SetWindowLongPtrW(ctx.found, GWLP_WNDPROC, (LONG_PTR)hemostat_drop_wndproc);
    return (hemostat_old_wndproc != NULL) ? 0 : -1;
}

// Bytes currently buffered (newline-separated UTF-8 paths).
int32_t hemostat_dropped_byte_len(void) {
    return (int32_t)hemostat_drop_len;
}

// Copies up to `cap` buffered bytes into `out`, removes them from the buffer, returns the count.
int32_t hemostat_take_dropped_files(uint8_t *out, uint64_t cap) {
    if (out == NULL || cap == 0u || hemostat_drop_len == 0u) return 0;
    uint64_t n = hemostat_drop_len < cap ? hemostat_drop_len : cap;
    memcpy(out, hemostat_drop_buf, (size_t)n);
    hemostat_drop_len -= n;
    if (hemostat_drop_len > 0u) {
        memmove(hemostat_drop_buf, hemostat_drop_buf + n, (size_t)hemostat_drop_len);
    }
    return (int32_t)n;
}

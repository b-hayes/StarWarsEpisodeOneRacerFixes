/*
 * ddraw.dll shim for Star Wars Episode I Racer.
 *
 * The game keeps at most 64 display modes. Modern systems report every size in
 * 8, 16 and 32bpp, so the list fills up before 4K. The game only uses 16bpp, so
 * this hides everything else and forwards the rest to the game's own ddraw.dll,
 * renamed to ddraw_orig.dll.
 *
 * Build (Zig 0.17.1), from the repo root:
 *   zig cc -target x86-windows-gnu -O2 -s -shared -o ddraw_4k.dll ddraw-fix/ddraw.c
 */
#define WIN32_LEAN_AND_MEAN
#define CINTERFACE
#define COBJMACROS
#include <windows.h>
#include <ddraw.h>

static const GUID IID_DD4 =
    {0x9c59509a, 0x39bd, 0x11d1, {0x8c, 0x4a, 0x00, 0xc0, 0x4f, 0xd9, 0x30, 0xc5}};

typedef HRESULT(WINAPI *CreateFn)(GUID *, LPDIRECTDRAW *, IUnknown *);
typedef HRESULT(WINAPI *EnumerateFn)(LPDDENUMCALLBACKA, LPVOID);
typedef HRESULT(WINAPI *EnumModesFn)(IDirectDraw4 *, DWORD, LPDDSURFACEDESC2,
                                     LPVOID, LPDDENUMMODESCALLBACK2);

static HMODULE self;
static EnumModesFn realEnumModes;

typedef struct {
    LPDDENUMMODESCALLBACK2 callback;
    LPVOID context;
} EnumState;

static FARPROC original(const char *name)
{
    static HMODULE dll;
    if (!dll) {
        static const char file[] = "ddraw_orig.dll";
        char path[MAX_PATH];
        DWORD len = GetModuleFileNameA(self, path, MAX_PATH);
        if (!len || len >= MAX_PATH)
            return NULL;
        while (len && path[len - 1] != '\\')
            len--;
        if (len + sizeof(file) > MAX_PATH)
            return NULL;
        lstrcpyA(path + len, file);
        dll = LoadLibraryA(path);
        if (!dll) {
            MessageBoxA(NULL, "ddraw_orig.dll is missing. Run setup.bat again.",
                        "SWE1 Racer 4K fix", MB_ICONERROR);
            return NULL;
        }
    }
    return GetProcAddress(dll, name);
}

static HRESULT WINAPI onlyColour16(LPDDSURFACEDESC2 mode, LPVOID context)
{
    EnumState *state = context;
    if (mode->ddpfPixelFormat.dwRGBBitCount != 16)
        return DDENUMRET_OK;
    return state->callback(mode, state->context);
}

static HRESULT WINAPI enumModes(IDirectDraw4 *dd, DWORD flags, LPDDSURFACEDESC2 filter,
                                LPVOID context, LPDDENUMMODESCALLBACK2 callback)
{
    EnumState state = {callback, context};
    if (!callback)
        return realEnumModes(dd, flags, filter, context, callback);
    return realEnumModes(dd, flags, filter, &state, onlyColour16);
}

static void hookEnumModes(LPDIRECTDRAW dd)
{
    IDirectDraw4 *dd4 = NULL;
    EnumModesFn *slot;
    DWORD old;

    if (FAILED(IDirectDraw_QueryInterface(dd, &IID_DD4, (void **)&dd4)) || !dd4)
        return;
    slot = (EnumModesFn *)&dd4->lpVtbl->EnumDisplayModes;
    if (*slot != enumModes && VirtualProtect(slot, sizeof(*slot), PAGE_READWRITE, &old)) {
        realEnumModes = *slot;
        *slot = enumModes;
        VirtualProtect(slot, sizeof(*slot), old, &old);
    }
    IDirectDraw4_Release(dd4);
}

HRESULT WINAPI shimCreate(GUID *guid, LPDIRECTDRAW *out, IUnknown *outer)
{
    CreateFn create = (CreateFn)original("DirectDrawCreate");
    HRESULT hr = create ? create(guid, out, outer) : DDERR_GENERIC;
    if (SUCCEEDED(hr) && out && *out)
        hookEnumModes(*out);
    return hr;
}

HRESULT WINAPI shimEnumerate(LPDDENUMCALLBACKA callback, LPVOID context)
{
    EnumerateFn enumerate = (EnumerateFn)original("DirectDrawEnumerateA");
    return enumerate ? enumerate(callback, context) : DDERR_GENERIC;
}

__asm__(".section .drectve,\"yn\"\n"
        ".ascii \" -export:DirectDrawCreate=shimCreate@12\"\n"
        ".ascii \" -export:DirectDrawEnumerateA=shimEnumerate@8\"\n"
        ".text\n");

BOOL WINAPI DllMain(HINSTANCE instance, DWORD reason, LPVOID reserved)
{
    (void)reserved;
    if (reason == DLL_PROCESS_ATTACH) {
        self = instance;
        DisableThreadLibraryCalls(instance);
    }
    return TRUE;
}

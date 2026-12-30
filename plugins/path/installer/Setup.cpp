// 3Dster setup: puts the two plugin files and the Plus Pack into the Resolume folders of this user. It needs no administrator,
// changes nothing else, writes no registry keys and sends nothing.
//
// Without a window: /quiet installs everything. /plugin leaves the Plus Pack out, /remove takes the plugin out, "/documents:PATH" works in another Documents folder.
// It ends with 0 done, 1 cancelled, 2 no Resolume folder, 3 Resolume is running, 4 a file could not be written or removed.
#define UNICODE
#define NOMINMAX
#include <windows.h>
#include <bcrypt.h>
#include <commctrl.h>
#include <compressapi.h>
#include <shellapi.h>
#include <shlobj.h>
#include <tlhelp32.h>

#include <string>
#include <vector>

#include "payload.h"                                       // made by build.py: struct File, kFiles, VERSION

using std::wstring;
using std::vector;

enum Result { kDone, kCancelled, kNoFolder, kRunning, kFailed };

static const wchar_t* kTitle = L"3Dster " VERSION;
static const wchar_t* kPage = L"https://jbrick2070.github.io/resolume-cowork-helper-mcp-automation/3dster/";
static HINSTANCE gModule;
static wstring gError;

static bool IsFolder(const wstring& p) { DWORD a = GetFileAttributesW(p.c_str()); return a != INVALID_FILE_ATTRIBUTES && (a & FILE_ATTRIBUTE_DIRECTORY); }
static bool IsFile(const wstring& p) { DWORD a = GetFileAttributesW(p.c_str()); return a != INVALID_FILE_ATTRIBUTES && !(a & FILE_ATTRIBUTE_DIRECTORY); }

static bool Fail(const wstring& what, const wstring& path, DWORD code)
{
	wchar_t* text = nullptr;
	FormatMessageW(FORMAT_MESSAGE_ALLOCATE_BUFFER | FORMAT_MESSAGE_FROM_SYSTEM | FORMAT_MESSAGE_IGNORE_INSERTS, nullptr, code, 0, (wchar_t*)&text, 0, nullptr);
	gError = what + L"\n" + path + L"\n\n" + (text ? text : L"");
	if (text) LocalFree(text);
	return false;
}

static bool Sha256(const void* data, size_t size, unsigned char out[32])
{
	return BCRYPT_SUCCESS(BCryptHash(BCRYPT_SHA256_ALG_HANDLE, nullptr, 0, (PUCHAR)data, (ULONG)size, out, 32));
}

static bool ReadAll(const wstring& path, vector<unsigned char>& out)
{
	HANDLE f = CreateFileW(path.c_str(), GENERIC_READ, FILE_SHARE_READ, nullptr, OPEN_EXISTING, 0, nullptr);
	if (f == INVALID_HANDLE_VALUE) return false;
	LARGE_INTEGER n{};
	bool ok = GetFileSizeEx(f, &n) && n.QuadPart < 1 << 30;
	DWORD got = 0;
	if (ok) { out.resize((size_t)n.QuadPart); ok = out.empty() || (ReadFile(f, out.data(), (DWORD)out.size(), &got, nullptr) && got == out.size()); }
	CloseHandle(f);
	return ok;
}

static bool Same(const wstring& path, const File& file)
{
	vector<unsigned char> have; unsigned char h[32];
	return ReadAll(path, have) && Sha256(have.data(), have.size(), h) && !memcmp(h, file.sha256, 32);
}

static bool Unpack(const File& file, vector<unsigned char>& out)
{
	HRSRC r = FindResourceW(gModule, MAKEINTRESOURCEW(file.resource), MAKEINTRESOURCEW(10));
	const void* packed = r ? LockResource(LoadResource(gModule, r)) : nullptr;
	DECOMPRESSOR_HANDLE d = nullptr; SIZE_T done = 0; unsigned char h[32];
	out.resize(file.size);
	bool ok = packed && CreateDecompressor(COMPRESS_ALGORITHM_LZMS, nullptr, &d) && Decompress(d, packed, SizeofResource(gModule, r), out.data(), out.size(), &done)
		&& done == file.size && Sha256(out.data(), out.size(), h) && !memcmp(h, file.sha256, 32);
	if (d) CloseDecompressor(d);
	return ok;
}

static wstring Documents(const wstring& given)
{
	if (!given.empty()) return given;
	wstring out; PWSTR p = nullptr;
	if (SUCCEEDED(SHGetKnownFolderPath(FOLDERID_Documents, 0, nullptr, &p))) out = p;      // follows OneDrive
	CoTaskMemFree(p);
	return out;
}

static vector<wstring> Homes(const wstring& documents)
{
	vector<wstring> out;
	for (const wchar_t* name : { L"\\Resolume Avenue", L"\\Resolume Arena" })
		if (!documents.empty() && IsFolder(documents + name)) out.push_back(documents + name);
	return out;
}

static bool ResolumeRuns()
{
	HANDLE s = CreateToolhelp32Snapshot(TH32CS_SNAPPROCESS, 0);
	PROCESSENTRY32W e{ sizeof e }; bool found = false;
	for (BOOL more = Process32FirstW(s, &e); more && !found; more = Process32NextW(s, &e))
		found = !_wcsicmp(e.szExeFile, L"Avenue.exe") || !_wcsicmp(e.szExeFile, L"Arena.exe");
	CloseHandle(s);
	return found;
}

static wstring Join(const vector<wstring>& v) { wstring out; for (auto& s : v) out += L"\n" + s; return out; }

// Written beside its place first and checked, then moved over the old file in one go: a full disk or a pulled plug leaves the old one whole.
static bool Put(const File& file, const vector<unsigned char>& bytes, const wstring& home)
{
	wstring folder = home + L"\\" + file.folder, path = folder + L"\\" + file.name, fresh = path + L".new";
	int e = SHCreateDirectoryExW(nullptr, folder.c_str(), nullptr);
	if (e != ERROR_SUCCESS && !IsFolder(folder)) return Fail(L"This folder could not be made:", folder, e);
	if (Same(path, file)) return true;
	HANDLE f = CreateFileW(fresh.c_str(), GENERIC_WRITE, 0, nullptr, CREATE_ALWAYS, FILE_ATTRIBUTE_NORMAL, nullptr);
	if (f == INVALID_HANDLE_VALUE) return Fail(L"This file could not be written:", path, GetLastError());
	DWORD wrote = 0;
	bool ok = WriteFile(f, bytes.data(), (DWORD)bytes.size(), &wrote, nullptr) && wrote == bytes.size() && FlushFileBuffers(f);
	DWORD code = GetLastError();
	CloseHandle(f);
	if (ok && !Same(fresh, file)) { ok = false; code = ERROR_CRC; }
	if (ok && file.plus && IsFile(path))                   // a show or a preset that the user may have changed: theirs is kept
	{
		wstring name = file.name; size_t dot = name.rfind(L'.');
		for (int n = 1; ok; n++)
		{
			wstring kept = folder + L"\\" + name.substr(0, dot) + L" (your copy" + (n > 1 ? L" " + std::to_wstring(n) : L"") + L")" + (file.keepAs ? file.keepAs : name.substr(dot).c_str());
			if (IsFile(kept)) continue;
			ok = MoveFileExW(path.c_str(), kept.c_str(), 0); code = GetLastError();
			break;
		}
	}
	if (ok) { ok = MoveFileExW(fresh.c_str(), path.c_str(), MOVEFILE_REPLACE_EXISTING | MOVEFILE_WRITE_THROUGH); code = GetLastError(); }
	if (!ok) { DeleteFileW(fresh.c_str()); return Fail(L"This file could not be written:", path, code); }
	return true;
}

static bool Install(const vector<wstring>& homes, bool plus)
{
	for (const File& file : kFiles)
	{
		if (file.plus && !plus) continue;
		vector<unsigned char> bytes;
		if (!Unpack(file, bytes)) return Fail(L"This setup file is damaged. Please download it again.", file.name, ERROR_CRC);
		for (auto& home : homes)
			if (!(file.plus && home.find(L"Resolume Avenue") == wstring::npos) && !Put(file, bytes, home)) return false;      // the show is made for Avenue
	}
	return true;
}

static bool Remove(const vector<wstring>& homes)
{
	for (const File& file : kFiles)
		for (auto& home : homes)
		{
			wstring path = home + L"\\" + file.folder + L"\\" + file.name;
			if (!file.plus && IsFile(path) && !DeleteFileW(path.c_str())) return Fail(L"This file could not be removed:", path, GetLastError());
		}
	return true;
}

static bool Installed(const vector<wstring>& homes)
{
	for (auto& home : homes) for (const File& f : kFiles) if (!f.plus && IsFile(home + L"\\" + f.folder + L"\\" + f.name)) return true;
	return false;
}

static HRESULT CALLBACK Links(HWND w, UINT what, WPARAM, LPARAM l, LONG_PTR)
{
	if (what == TDN_HYPERLINK_CLICKED) ShellExecuteW(w, L"open", (const wchar_t*)l, nullptr, nullptr, SW_SHOWNORMAL);
	return S_OK;
}

static TASKDIALOGCONFIG Dialog(const wchar_t* head, const wstring& text)
{
	TASKDIALOGCONFIG c{ sizeof c };
	c.hInstance = gModule; c.pszWindowTitle = kTitle; c.pszMainInstruction = head; c.pszContent = text.c_str();
	c.dwFlags = TDF_ENABLE_HYPERLINKS | TDF_ALLOW_DIALOG_CANCELLATION | TDF_USE_HICON_MAIN; c.pfCallback = Links; c.cxWidth = 260;
	c.hMainIcon = (HICON)LoadImageW(gModule, MAKEINTRESOURCEW(1), IMAGE_ICON, GetSystemMetrics(SM_CXICON), GetSystemMetrics(SM_CYICON), 0);
	return c;
}

static int Say(const wchar_t* head, const wstring& text, TASKDIALOG_COMMON_BUTTON_FLAGS buttons = TDCBF_CLOSE_BUTTON)
{
	TASKDIALOGCONFIG c = Dialog(head, text); c.dwCommonButtons = buttons;
	int pressed = IDCANCEL;
	TaskDialogIndirect(&c, &pressed, nullptr, nullptr);
	return pressed;
}

struct Job { const vector<wstring>* homes; bool plus, remove, ok; HWND window; };

static DWORD WINAPI Work(void* p)
{
	Job& j = *(Job*)p;
	j.ok = j.remove ? Remove(*j.homes) : Install(*j.homes, j.plus);
	PostMessageW(j.window, TDM_CLICK_BUTTON, IDOK, 0);
	return 0;
}

static HRESULT CALLBACK Busy(HWND w, UINT what, WPARAM button, LPARAM, LONG_PTR data)
{
	if (what == TDN_CREATED)
	{
		SendMessageW(w, TDM_SET_PROGRESS_BAR_MARQUEE, TRUE, 0);
		SendMessageW(w, TDM_ENABLE_BUTTON, IDOK, FALSE);
		((Job*)data)->window = w;
		HANDLE t = CreateThread(nullptr, 0, Work, (void*)data, 0, nullptr);
		if (t) CloseHandle(t); else Work((void*)data);
	}
	return what == TDN_BUTTON_CLICKED && button != IDOK ? S_FALSE : S_OK;              // it cannot be closed half way
}

static bool Run(const vector<wstring>& homes, bool plus, bool remove)
{
	Job j{ &homes, plus, remove, false, nullptr };
	const wstring wait = L"A few seconds.";                                              // the dialog keeps a pointer into it
	TASKDIALOGCONFIG c = Dialog(remove ? L"Removing 3Dster" : L"Installing 3Dster", wait);
	c.dwFlags = TDF_SHOW_MARQUEE_PROGRESS_BAR | TDF_USE_HICON_MAIN; c.dwCommonButtons = TDCBF_OK_BUTTON; c.pfCallback = Busy; c.lpCallbackData = (LONG_PTR)&j;
	if (FAILED(TaskDialogIndirect(&c, nullptr, nullptr, nullptr))) j.ok = remove ? Remove(homes) : Install(homes, plus);
	return j.ok;
}

int WINAPI wWinMain(HINSTANCE module, HINSTANCE, PWSTR, int)
{
	SetDefaultDllDirectories(LOAD_LIBRARY_SEARCH_SYSTEM32);                            // nothing beside the download is ever loaded
	gModule = module;
	bool quiet = false, plus = true, remove = false; wstring given;
	int n = 0; wchar_t** arg = CommandLineToArgvW(GetCommandLineW(), &n);
	for (int i = 1; i < n; i++)
	{
		wstring a = arg[i];
		if (a == L"/quiet") quiet = true; else if (a == L"/plugin") plus = false; else if (a == L"/remove") remove = true;
		else if (!a.compare(0, 11, L"/documents:")) given = a.substr(11);
	}
	wstring documents = Documents(given); vector<wstring> homes = Homes(documents);
	if (quiet)
	{
		if (homes.empty()) return kNoFolder;
		if (ResolumeRuns()) return kRunning;
		return (remove ? Remove(homes) : Install(homes, plus)) ? kDone : kFailed;
	}
	while (homes.empty())
	{
		if (Say(L"Resolume was not found", L"There is no Resolume folder in your Documents:\n" + documents + L"\n\nInstall Resolume and start it once. Then press Retry.", TDCBF_RETRY_BUTTON | TDCBF_CANCEL_BUTTON) != IDRETRY) return kCancelled;
		homes = Homes(documents);
	}
	bool have = Installed(homes), avenue = IsFolder(documents + L"\\Resolume Avenue");
	wstring text = avenue ? L"The plugin, and a whole show ready to play: 28 tabs, 224 scenes, all moving to your music. Open it and click. A mouse is enough.\n\n"
		L"Hey, got an Akai APC40 mkII? Its profile comes along too (optional)." : L"3D models that play your music. Free and open source.";
	wstring where = L"It goes into:" + Join(homes) + L"\nNothing else on your computer is changed. Your own shows stay as they are.";
	TASKDIALOGCONFIG c = Dialog(have ? L"3Dster is already here" : L"Install 3Dster", text);
	vector<TASKDIALOG_BUTTON> b;
	if (avenue) b.push_back({ 101, L"Install everything\nThe plugin, the show and the APC40 profile. Free." });
	b.push_back({ 103, avenue ? L"Only the plugin\nWithout the show" : L"Install\nThe show is left out: it needs Resolume Avenue" });
	if (have) b.push_back({ 102, L"Remove 3Dster\nTakes the two plugin files out again" });
	c.pButtons = b.data(); c.cButtons = (UINT)b.size(); c.nDefaultButton = b[0].nButtonID; c.dwCommonButtons = TDCBF_CANCEL_BUTTON; c.dwFlags |= TDF_USE_COMMAND_LINKS;
	c.pszFooter = where.c_str();
	int pressed = 0;
	if (FAILED(TaskDialogIndirect(&c, &pressed, nullptr, nullptr)) || pressed < 101 || pressed > 103) return kCancelled;
	remove = pressed == 102; plus = pressed == 101;
	while (ResolumeRuns())
		if (Say(L"Please close Resolume", L"Save your show and close Resolume. Then press Retry.", TDCBF_RETRY_BUTTON | TDCBF_CANCEL_BUTTON) != IDRETRY) return kCancelled;
	if (!Run(homes, plus, remove))
	{
		Say(L"That did not work", gError + L"\nYou can also copy the two files by hand: <a href=\"" + kPage + L"#install\">how to</a>");
		return kFailed;
	}
	if (remove) Say(L"3Dster is removed", L"Your shows and the Plus Pack are still there.");
	else
	{
		wstring next = plus ? L"1. Start Resolume.\n2. Choose Composition, Open, and pick \"3Dster Plus Pack\".\n3. Under Preferences, Audio, choose the input your music comes in on.\n4. Click any clip. Each of the 28 tabs is another world."
			L"\n\nHey, got an APC40 mkII? The show brings its profile along: \"APC 40 MK II - 3Dster Plus Pack\"."
			L"\n\nFor your own shows: 3Dster is under Sources, 3Dster FX under Effects."
			: L"1. Start Resolume.\n2. Look for 3Dster under Sources and drag it onto an empty clip.\n3. Does your music come from the sound input? Open the fold Sound and set Sound From to External.";
		Say(L"3Dster is installed", next + L"\n\n<a href=\"" + kPage + L"#how\">Watch the how-to film</a>    <a href=\"" + kPage + L"guide.html\">Read the guide</a>");
	}
	return kDone;
}

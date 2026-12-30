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

#include <iterator>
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

static bool Fail(const wstring& what, const wstring& path, DWORD code)
{
	wchar_t* text = nullptr;
	FormatMessageW(FORMAT_MESSAGE_ALLOCATE_BUFFER | FORMAT_MESSAGE_FROM_SYSTEM | FORMAT_MESSAGE_IGNORE_INSERTS, nullptr, code, 0, (wchar_t*)&text, 0, nullptr);
	gError = what + L"\n" + path + L"\n\n" + (text ? text : L"");
	if (text) LocalFree(text);
	return false;
}

// 1 a file, 0 nothing there, -1 Windows will not say (access denied, say): that is not the same as nothing there.
static int Look(const wstring& path)
{
	DWORD a = GetFileAttributesW(path.c_str());
	if (a != INVALID_FILE_ATTRIBUTES) return !(a & FILE_ATTRIBUTE_DIRECTORY);
	DWORD code = GetLastError();
	if (code == ERROR_FILE_NOT_FOUND || code == ERROR_PATH_NOT_FOUND) return 0;
	Fail(L"Windows does not allow a look at this file:", path, code);
	return -1;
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
	if (s == INVALID_HANDLE_VALUE) return false;           // cannot tell: go on, a file in use does not move and all is put back
	PROCESSENTRY32W e{ sizeof e }; bool found = false;
	for (BOOL more = Process32FirstW(s, &e); more && !found; more = Process32NextW(s, &e))
		found = !_wcsicmp(e.szExeFile, L"Avenue.exe") || !_wcsicmp(e.szExeFile, L"Arena.exe");
	CloseHandle(s);
	return found;
}

static wstring Join(const vector<wstring>& v) { wstring out; for (auto& s : v) out += L"\n" + s; return out; }

static bool Ends(const wstring& s, const wstring& end) { return s.size() >= end.size() && !s.compare(s.size() - end.size(), end.size(), end); }

// Names for this run only: whatever else lies there is never written over or deleted.
static wstring Tail()
{
	static const wstring tail = L"." + std::to_wstring(GetCurrentProcessId()) + L"-" + std::to_wstring(GetTickCount64());
	return tail;
}

static void Discard(const wstring& path) { SetFileAttributesW(path.c_str(), FILE_ATTRIBUTE_NORMAL); DeleteFileW(path.c_str()); }

// One file on its way. The new one waits beside its place; of a plugin file that is there, the old one is kept under a second name until all is done.
struct Change
{
	const File* file; wstring folder, path, fresh, old, kept;                    // kept: what the user's show or preset is called now
	bool placed;
};

static bool Prepare(Change& c, const vector<unsigned char>& bytes)
{
	int e = SHCreateDirectoryExW(nullptr, c.folder.c_str(), nullptr);
	if (e != ERROR_SUCCESS && !IsFolder(c.folder)) return Fail(L"This folder could not be made:", c.folder, e);
	int there = Look(c.path);
	if (there < 0) return false;
	if (Same(c.path, *c.file)) return true;
	wstring fresh = c.path + Tail() + L".new";
	HANDLE f = CreateFileW(fresh.c_str(), GENERIC_WRITE, 0, nullptr, CREATE_NEW, FILE_ATTRIBUTE_NORMAL, nullptr);
	if (f == INVALID_HANDLE_VALUE) return Fail(L"This file could not be written:", c.path, GetLastError());
	c.fresh = fresh;
	DWORD wrote = 0;
	bool ok = WriteFile(f, bytes.data(), (DWORD)bytes.size(), &wrote, nullptr) && wrote == bytes.size() && FlushFileBuffers(f);
	DWORD code = GetLastError();
	CloseHandle(f);
	if (ok && !Same(fresh, *c.file)) { ok = false; code = ERROR_CRC; }
	if (ok && !c.file->plus && there)                      // a copy: the old one stays in its place until the new one takes it in one go
	{
		wstring old = c.path + Tail() + L".old";
		ok = CopyFileW(c.path.c_str(), old.c_str(), TRUE); code = GetLastError();
		if (ok) c.old = old;
	}
	return ok || Fail(L"This file could not be written:", c.path, code);
}

static bool Place(Change& c)
{
	const File& file = *c.file; DWORD code = 0;
	if (!file.plus)                                        // moved over the old file in one go: a pulled plug leaves one of them whole
	{
		c.placed = MoveFileExW(c.fresh.c_str(), c.path.c_str(), (c.old.empty() ? 0 : MOVEFILE_REPLACE_EXISTING) | MOVEFILE_WRITE_THROUGH);
		return c.placed || Fail(L"This file could not be written:", c.path, GetLastError());
	}
	wstring name = file.name; size_t dot = name.rfind(L'.');
	for (int tries = 1;; tries++)
	{
		int there = Look(c.path);
		if (there < 0) return false;
		for (int n = 1; there; n++)                        // a show or a preset that the user may have changed: theirs is kept
		{
			wstring kept = c.folder + L"\\" + name.substr(0, dot) + L" (your copy" + (n > 1 ? L" " + std::to_wstring(n) : L"") + L")" + (file.keepAs ? file.keepAs : name.substr(dot).c_str());
			if (MoveFileExW(c.path.c_str(), kept.c_str(), 0)) { if (c.kept.empty()) c.kept = kept; break; }
			code = GetLastError();
			if (code != ERROR_ALREADY_EXISTS && code != ERROR_FILE_EXISTS) return Fail(L"This file could not be written:", c.path, code);
		}
		// Not over anything: what OneDrive or anybody has put there in the meantime is the user's too.
		if (MoveFileExW(c.fresh.c_str(), c.path.c_str(), MOVEFILE_WRITE_THROUGH)) return c.placed = true;
		code = GetLastError();
		if ((code != ERROR_ALREADY_EXISTS && code != ERROR_FILE_EXISTS) || tries == 3) return Fail(L"This file could not be written:", c.path, code);
	}
}

// Back to what was there. What cannot go back stays where it is, and the message says where.
static void PutBack(Change& c)
{
	if (!c.file->plus && !c.old.empty())
	{
		if (c.placed && !MoveFileExW(c.old.c_str(), c.path.c_str(), MOVEFILE_REPLACE_EXISTING | MOVEFILE_WRITE_THROUGH))
		{
			gError += L"\nThe one from before is here:\n" + c.old;
			c.old.clear();                                 // so that it is not tidied away
		}
		return;
	}
	if (c.placed && Same(c.path, *c.file)) DeleteFileW(c.path.c_str());
	if (!c.kept.empty() && !MoveFileExW(c.kept.c_str(), c.path.c_str(), MOVEFILE_WRITE_THROUGH)) gError += L"\nThe one from before is here:\n" + c.kept;
}

// Everything is unpacked, written and checked before anything changes; when a step fails after that, the earlier ones are undone.
static Result Install(const vector<wstring>& homes, bool plus)
{
	vector<vector<unsigned char>> bytes(std::size(kFiles));
	vector<Change> all;
	for (size_t i = 0; i < std::size(kFiles); i++)
	{
		const File& file = kFiles[i];
		for (auto& home : homes)
		{
			if (file.plus && !(plus && Ends(home, L"\\Resolume Avenue"))) continue;       // the show is made for Avenue
			if (bytes[i].empty() && !Unpack(file, bytes[i])) { Fail(L"This setup file is damaged. Please download it again.", file.name, ERROR_CRC); return kFailed; }
			wstring folder = home + L"\\" + file.folder;
			all.push_back({ &file, folder, folder + L"\\" + file.name });
		}
	}
	Result r = kDone;
	for (Change& c : all)
		if (!Prepare(c, bytes[c.file - kFiles])) { r = kFailed; break; }
	if (r == kDone && ResolumeRuns()) r = kRunning;        // it may have been started while we unpacked; nothing has changed yet
	for (size_t i = 0; r == kDone && i < all.size(); i++)
		if (!all[i].fresh.empty() && !Place(all[i]))
		{
			r = kFailed;
			for (size_t n = i + 1; n--;) if (!all[n].fresh.empty()) PutBack(all[n]);
		}
	for (Change& c : all)                                  // our own temporary names, nothing else
	{
		if (!c.fresh.empty() && !c.placed) Discard(c.fresh);
		if (!c.old.empty()) Discard(c.old);
	}
	return r;
}

// Both plugin files or neither: moved aside first, then marked for deletion (which can still be taken back), then let go.
static Result Remove(const vector<wstring>& homes)
{
	vector<wstring> there;
	for (const File& file : kFiles)
		for (auto& home : homes)
		{
			if (file.plus) continue;
			wstring path = home + L"\\" + file.folder + L"\\" + file.name;
			int look = Look(path);
			if (look < 0) return kFailed;
			if (look) there.push_back(path);
		}
	if (ResolumeRuns()) return kRunning;
	const wstring tail = Tail() + L".old";
	vector<HANDLE> marked; size_t moved = 0; DWORD code = 0; wstring stuck;
	for (; moved < there.size(); moved++)
		if (!MoveFileExW(there[moved].c_str(), (there[moved] + tail).c_str(), MOVEFILE_WRITE_THROUGH)) { code = GetLastError(); stuck = there[moved]; break; }
	FILE_DISPOSITION_INFO gone{ TRUE }, stay{ FALSE };
	for (size_t i = 0; stuck.empty() && i < there.size(); i++)
	{
		HANDLE f = CreateFileW((there[i] + tail).c_str(), DELETE, FILE_SHARE_READ | FILE_SHARE_WRITE | FILE_SHARE_DELETE, nullptr, OPEN_EXISTING, 0, nullptr);
		if (f != INVALID_HANDLE_VALUE) marked.push_back(f);
		if (f == INVALID_HANDLE_VALUE || !SetFileInformationByHandle(f, FileDispositionInfo, &gone, sizeof gone)) { code = GetLastError(); stuck = there[i]; }
	}
	for (HANDLE f : marked)
	{
		if (!stuck.empty()) SetFileInformationByHandle(f, FileDispositionInfo, &stay, sizeof stay);
		CloseHandle(f);
	}
	if (stuck.empty()) return kDone;
	Fail(L"This file could not be removed:", stuck, code);
	while (moved--)
		if (!MoveFileExW((there[moved] + tail).c_str(), there[moved].c_str(), MOVEFILE_WRITE_THROUGH)) gError += L"\nThe one from before is here:\n" + there[moved] + tail;
	return kFailed;
}

// 1 the plugin is there, 0 it is not, -1 Windows will not say.
static int Installed(const vector<wstring>& homes)
{
	for (auto& home : homes)
		for (const File& f : kFiles)
		{
			int look = f.plus ? 0 : Look(home + L"\\" + f.folder + L"\\" + f.name);
			if (look) return look;
		}
	return 0;
}

// One setup at a time on this computer's user.
static Result Do(const vector<wstring>& homes, bool plus, bool remove)
{
	HANDLE one = CreateMutexW(nullptr, FALSE, L"Local\\3DsterSetup");
	DWORD got = one ? WaitForSingleObject(one, 10000) : WAIT_FAILED;
	Result r = kFailed;
	if (got == WAIT_OBJECT_0 || got == WAIT_ABANDONED)
	{
		r = remove ? Remove(homes) : Install(homes, plus);
		ReleaseMutex(one);
	}
	else gError = L"Another 3Dster setup is running. Let it finish, then try again.";
	if (one) CloseHandle(one);
	return r;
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

struct Job { const vector<wstring>* homes; bool plus, remove; Result result; HWND window; };

static DWORD WINAPI Work(void* p)
{
	Job& j = *(Job*)p;
	j.result = Do(*j.homes, j.plus, j.remove);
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

static Result Run(const vector<wstring>& homes, bool plus, bool remove)
{
	Job j{ &homes, plus, remove, kFailed, nullptr };
	const wstring wait = L"A few seconds.";                                              // the dialog keeps a pointer into it
	TASKDIALOGCONFIG c = Dialog(remove ? L"Removing 3Dster" : L"Installing 3Dster", wait);
	c.dwFlags = TDF_SHOW_MARQUEE_PROGRESS_BAR | TDF_USE_HICON_MAIN; c.dwCommonButtons = TDCBF_OK_BUTTON; c.pfCallback = Busy; c.lpCallbackData = (LONG_PTR)&j;
	if (FAILED(TaskDialogIndirect(&c, nullptr, nullptr, nullptr))) j.result = Do(homes, plus, remove);
	return j.result;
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
		return Do(homes, plus, remove);
	}
	while (homes.empty())
	{
		if (Say(L"Resolume was not found", L"There is no Resolume folder in your Documents:\n" + documents + L"\n\nInstall Resolume and start it once. Then press Retry.", TDCBF_RETRY_BUTTON | TDCBF_CANCEL_BUTTON) != IDRETRY) return kCancelled;
		documents = Documents(given); homes = Homes(documents);     // asked anew: OneDrive may have come back
	}
	int there = Installed(homes);
	if (there < 0) { Say(L"That did not work", gError); return kFailed; }
	bool have = there > 0, avenue = IsFolder(documents + L"\\Resolume Avenue");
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
	Result result;
	do                                                     // started again while we were unpacking: ask again, nothing has changed
	{
		while (ResolumeRuns())
			if (Say(L"Please close Resolume", L"Save your show and close Resolume. Then press Retry.", TDCBF_RETRY_BUTTON | TDCBF_CANCEL_BUTTON) != IDRETRY) return kCancelled;
		result = Run(homes, plus, remove);
	} while (result == kRunning);
	if (result != kDone)
	{
		Say(L"That did not work", gError + L"\nYou can also copy the two files by hand: <a href=\"" + kPage + L"#install\">how to</a>");
		return kFailed;
	}
	if (remove) Say(L"3Dster is removed", L"Your shows and the Plus Pack are still there.");
	else
	{
		wstring next = plus ? L"1. Start Resolume.\n2. Choose Composition, Open, and pick \"3Dster Plus Pack\".\n3. Under Preferences, Audio, choose the input your music comes in on.\n4. Click any clip. Each of the 28 tabs is another world."
			L"\n\nHey, got an APC40 mkII? Choose its profile once, under Shortcuts, Edit MIDI: \"APC 40 MK II - 3Dster Plus Pack\". The one you use now stays until you do."
			L"\n\nFor your own shows: 3Dster is under Sources, 3Dster FX under Effects."
			: L"1. Start Resolume.\n2. Look for 3Dster under Sources and drag it onto an empty clip.\n3. Does your music come from the sound input? Open the fold Sound and set Sound From to External.";
		Say(L"3Dster is installed", next + L"\n\n<a href=\"" + kPage + L"#how\">Watch the how-to film</a>    <a href=\"" + kPage + L"guide.html\">Read the guide</a>");
	}
	return kDone;
}

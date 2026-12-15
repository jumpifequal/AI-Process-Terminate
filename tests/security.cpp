#include "../AIProcess-Terminate.cpp"
#include <cassert>
#include <iostream>

int wmain(int argc, wchar_t** argv)
{
    if (argc == 2 && wcscmp(argv[1], L"--fixture") == 0)
    {
        Sleep(15000);
        return 0;
    }

    assert(AutoRequested(L"-auto"));
    assert(AutoRequested(L" /auto "));
    assert(AutoRequested(L"other \"-auto\""));
    for (auto arg : {L"", L"-automatic", L"/auto=false", L"x-auto",
                     L"\"path /auto\"", L"/AUTO", L"C:/auto/file"})
        assert(!AutoRequested(arg));

    ProcessUser current;
    HANDLE self = GetCurrentProcess();
    PSID caller = current.Read(self);
    assert(caller);
    PROCESSENTRY32W entry = {};
    entry.th32ProcessID = GetCurrentProcessId();
    wchar_t file[MAX_PATH] = {};
    DWORD length = GetModuleFileNameW(nullptr, file, MAX_PATH);
    assert(length && length < MAX_PATH);
    wcscpy_s(entry.szExeFile, wcsrchr(file, L'\\') + 1);
    FILETIME now;
    GetSystemTimePreciseAsFileTime(&now);
    assert(EligibleProcess(self, entry, now, caller));
    assert(!EligibleProcess(self, entry, now, nullptr));
    assert(!EligibleProcess(self, entry, FILETIME{}, caller));
    BYTE other[SECURITY_MAX_SID_SIZE] = {};
    DWORD bytes = sizeof(other);
    assert(CreateWellKnownSid(WinNullSid, nullptr, other, &bytes));
    assert(!EligibleProcess(self, entry, now, other));
    assert(!EligibleProcess(nullptr, entry, now, caller));
    ++entry.th32ProcessID;
    assert(!EligibleProcess(self, entry, now, caller));
    --entry.th32ProcessID;
    wcscpy_s(entry.szExeFile, L"wrong-image.exe");
    assert(!EligibleProcess(self, entry, now, caller));
    std::cout << "PASS: exact switches, SID comparison, unknown identity, PID, creation time and image checks\n";
    return 0;
}

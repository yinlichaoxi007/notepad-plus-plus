; Unofficial Notepad++ local clean build installer.
; All-users install under Program Files, admin required. GPLv3.

!include "MUI2.nsh"
!include "FileFunc.nsh"
!include "x64.nsh"

!ifndef APPVERSION
  !define APPVERSION "8.9.9.1"
!endif

!define APPNAME "Notepad++ Local"
!define APPEXE "notepad++.exe"
!define REG_KEY "Software\Notepad++Local"
!define UNINST_KEY "Software\Microsoft\Windows\CurrentVersion\Uninstall\Notepad++Local"
!define CONTEXT_CLSID "{B298D29A-A6ED-11DE-BA8C-A68E55D89593}"

Name "${APPNAME} ${APPVERSION}"
OutFile "..\dist\Notepad++-local-x64-setup.exe"
InstallDir "$PROGRAMFILES64\Notepad++ Local"
InstallDirRegKey HKLM "${REG_KEY}" "InstallDir"
RequestExecutionLevel admin
Unicode true
SetCompressor /SOLID lzma
ManifestDPIAware true
BrandingText "Unofficial local clean build"

!define MUI_ICON "..\PowerEditor\installer\images\npp_inst.ico"
!define MUI_UNICON "..\PowerEditor\installer\images\npp_inst.ico"
!define MUI_ABORTWARNING
!define MUI_FINISHPAGE_RUN
!define MUI_FINISHPAGE_RUN_FUNCTION "LaunchNpp"
!define MUI_FINISHPAGE_LINK "Release page"
!define MUI_FINISHPAGE_LINK_LOCATION "https://github.com/yinlichaoxi007/notepad-plus-plus/releases"

!insertmacro MUI_PAGE_WELCOME
!insertmacro MUI_PAGE_LICENSE "..\LICENSE"
!insertmacro MUI_PAGE_DIRECTORY
!insertmacro MUI_PAGE_COMPONENTS
!insertmacro MUI_PAGE_INSTFILES
!insertmacro MUI_PAGE_FINISH

!insertmacro MUI_UNPAGE_CONFIRM
!insertmacro MUI_UNPAGE_INSTFILES

!define MUI_LANGDLL_REGISTRY_ROOT "HKLM"
!define MUI_LANGDLL_REGISTRY_KEY "${REG_KEY}"
!define MUI_LANGDLL_REGISTRY_VALUENAME "InstallerLanguage"
!insertmacro MUI_LANGUAGE "SimpChinese"
!insertmacro MUI_LANGUAGE "English"

VIProductVersion "${APPVERSION}"
VIAddVersionKey "ProductName" "${APPNAME}"
VIAddVersionKey "CompanyName" "Local clean build"
VIAddVersionKey "LegalCopyright" "GNU GPLv3"
VIAddVersionKey "FileDescription" "Notepad++ local clean build installer"
VIAddVersionKey "FileVersion" "${APPVERSION}"
VIAddVersionKey "ProductVersion" "${APPVERSION}"

Function .onInit
  SetShellVarContext all

  ${If} ${RunningX64}
    SetRegView 64
  ${Else}
    MessageBox MB_ICONSTOP "This build is x64 only and cannot be installed on 32-bit Windows."
    Abort
  ${EndIf}

  !insertmacro MUI_LANGDLL_DISPLAY
FunctionEnd

Function un.onInit
  SetShellVarContext all

  ${If} ${RunningX64}
    SetRegView 64
  ${Else}
    MessageBox MB_ICONSTOP "This build is x64 only and cannot be uninstalled on 32-bit Windows."
    Abort
  ${EndIf}
FunctionEnd

Section "Notepad++ Local (required)" SEC_MAIN
  SectionIn RO

  ; If an older shell extension is loaded by Explorer, move it aside first.
  IfFileExists "$INSTDIR\contextMenu\NppShell.dll" 0 noOldContextMenu
  ${DisableX64FSRedirection}
  ExecWait '"$WINDIR\System32\rundll32.exe" "$INSTDIR\contextMenu\NppShell.dll",CleanupDll'
  ${EnableX64FSRedirection}
noOldContextMenu:

  SetOutPath "$INSTDIR"
  File /r "..\dist\installer-stage\*.*"

  WriteUninstaller "$INSTDIR\uninstall.exe"

  ; Register the classic Explorer "Edit with Notepad++" command.
  IfFileExists "$INSTDIR\contextMenu\NppShell.dll" 0 noContextRegister
  ${DisableX64FSRedirection}
  ExecWait '"$WINDIR\System32\regsvr32.exe" /s "$INSTDIR\contextMenu\NppShell.dll"'
  ${EnableX64FSRedirection}
noContextRegister:

  WriteRegStr HKLM "${REG_KEY}" "InstallDir" "$INSTDIR"
  WriteRegStr HKLM "${REG_KEY}" "Version" "${APPVERSION}"

  WriteRegStr HKLM "${UNINST_KEY}" "DisplayName" "${APPNAME}"
  WriteRegStr HKLM "${UNINST_KEY}" "DisplayVersion" "${APPVERSION}"
  WriteRegStr HKLM "${UNINST_KEY}" "Publisher" "Local clean build"
  WriteRegStr HKLM "${UNINST_KEY}" "InstallLocation" "$INSTDIR"
  WriteRegStr HKLM "${UNINST_KEY}" "DisplayIcon" "$INSTDIR\${APPEXE},0"
  WriteRegStr HKLM "${UNINST_KEY}" "URLInfoAbout" "https://github.com/yinlichaoxi007/notepad-plus-plus/releases"
  WriteRegStr HKLM "${UNINST_KEY}" "UninstallString" '"$INSTDIR\uninstall.exe"'
  WriteRegStr HKLM "${UNINST_KEY}" "QuietUninstallString" '"$INSTDIR\uninstall.exe" /S'
  WriteRegDWORD HKLM "${UNINST_KEY}" "NoModify" 1
  WriteRegDWORD HKLM "${UNINST_KEY}" "NoRepair" 1

  CreateDirectory "$SMPROGRAMS\Notepad++ Local"
  CreateShortCut "$SMPROGRAMS\Notepad++ Local\Notepad++ Local.lnk" "$INSTDIR\${APPEXE}"
  CreateShortCut "$SMPROGRAMS\Notepad++ Local\Uninstall Notepad++ Local.lnk" "$INSTDIR\uninstall.exe"
SectionEnd

Section "Desktop shortcut" SEC_DESKTOP
  CreateShortCut "$DESKTOP\Notepad++ Local.lnk" "$INSTDIR\${APPEXE}"
SectionEnd

Section "Uninstall"
  Delete "$DESKTOP\Notepad++ Local.lnk"
  Delete "$SMPROGRAMS\Notepad++ Local\Notepad++ Local.lnk"
  Delete "$SMPROGRAMS\Notepad++ Local\Uninstall Notepad++ Local.lnk"
  RMDir "$SMPROGRAMS\Notepad++ Local"

  IfFileExists "$INSTDIR\contextMenu\NppShell.dll" 0 noContextUnregister
  ${DisableX64FSRedirection}
  ExecWait '"$WINDIR\System32\regsvr32.exe" /u /s "$INSTDIR\contextMenu\NppShell.dll"'
  ExecWait '"$WINDIR\System32\rundll32.exe" "$INSTDIR\contextMenu\NppShell.dll",CleanupDll'
  ${EnableX64FSRedirection}
noContextUnregister:

  DeleteRegKey HKLM "Software\Classes\*\shell\ANotepad++64"
  DeleteRegKey HKLM "Software\Classes\*\shellex\ContextMenuHandlers\ANotepad++64"
  DeleteRegKey HKLM "Software\Classes\CLSID\${CONTEXT_CLSID}"

  RMDir /r "$INSTDIR"

  DeleteRegKey HKLM "${REG_KEY}"
  DeleteRegKey HKLM "${UNINST_KEY}"
SectionEnd

Function LaunchNpp
  ExecShell "open" "$INSTDIR\${APPEXE}"
FunctionEnd

!insertmacro MUI_FUNCTION_DESCRIPTION_BEGIN
  !insertmacro MUI_DESCRIPTION_TEXT ${SEC_MAIN} "Notepad++ local clean build, including the Explorer context menu (required)."
  !insertmacro MUI_DESCRIPTION_TEXT ${SEC_DESKTOP} "Create a desktop shortcut."
!insertmacro MUI_FUNCTION_DESCRIPTION_END

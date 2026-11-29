; Unofficial Notepad++ local clean build installer.
; Per-user install, no admin prompt. GPLv3.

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

Name "${APPNAME} ${APPVERSION}"
OutFile "..\dist\Notepad++-local-x64-setup.exe"
InstallDir "$LOCALAPPDATA\Programs\Notepad++ Local"
InstallDirRegKey HKCU "${REG_KEY}" "InstallDir"
RequestExecutionLevel user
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

!define MUI_LANGDLL_REGISTRY_ROOT "HKCU"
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
  !insertmacro MUI_LANGDLL_DISPLAY
  SetShellVarContext current
  ${If} ${RunningX64}
    SetRegView 64
  ${EndIf}
FunctionEnd

Function un.onInit
  SetShellVarContext current
  ${If} ${RunningX64}
    SetRegView 64
  ${EndIf}
FunctionEnd

Section "Notepad++ Local (required)" SEC_MAIN
  SectionIn RO
  SetOutPath "$INSTDIR"
  File /r "..\dist\installer-stage\*.*"

  WriteUninstaller "$INSTDIR\uninstall.exe"

  WriteRegStr HKCU "${REG_KEY}" "InstallDir" "$INSTDIR"
  WriteRegStr HKCU "${REG_KEY}" "Version" "${APPVERSION}"

  WriteRegStr HKCU "${UNINST_KEY}" "DisplayName" "${APPNAME}"
  WriteRegStr HKCU "${UNINST_KEY}" "DisplayVersion" "${APPVERSION}"
  WriteRegStr HKCU "${UNINST_KEY}" "Publisher" "Local clean build"
  WriteRegStr HKCU "${UNINST_KEY}" "InstallLocation" "$INSTDIR"
  WriteRegStr HKCU "${UNINST_KEY}" "DisplayIcon" "$INSTDIR\${APPEXE},0"
  WriteRegStr HKCU "${UNINST_KEY}" "URLInfoAbout" "https://github.com/yinlichaoxi007/notepad-plus-plus/releases"
  WriteRegStr HKCU "${UNINST_KEY}" "UninstallString" '"$INSTDIR\uninstall.exe"'
  WriteRegStr HKCU "${UNINST_KEY}" "QuietUninstallString" '"$INSTDIR\uninstall.exe" /S'
  WriteRegDWORD HKCU "${UNINST_KEY}" "NoModify" 1
  WriteRegDWORD HKCU "${UNINST_KEY}" "NoRepair" 1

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

  RMDir /r "$INSTDIR"

  DeleteRegKey HKCU "${REG_KEY}"
  DeleteRegKey HKCU "${UNINST_KEY}"
SectionEnd

Function LaunchNpp
  ExecShell "open" "$INSTDIR\${APPEXE}"
FunctionEnd

!insertmacro MUI_FUNCTION_DESCRIPTION_BEGIN
  !insertmacro MUI_DESCRIPTION_TEXT ${SEC_MAIN} "Notepad++ local clean build (required)."
  !insertmacro MUI_DESCRIPTION_TEXT ${SEC_DESKTOP} "Create a desktop shortcut."
!insertmacro MUI_FUNCTION_DESCRIPTION_END

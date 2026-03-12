# -*- mode: python ; coding: utf-8 -*-


a = Analysis(
    ['c:\\Scripts\\FolderSizeManagerPy\\main_modern.py'],
    pathex=[],
    binaries=[],
    datas=[('c:\\Scripts\\FolderSizeManagerPy\\.venv\\Lib\\site-packages\\customtkinter', 'customtkinter'), ('c:\\Scripts\\FolderSizeManagerPy\\FolderSizeManagerPy 2 logo.ico', '.')],
    hiddenimports=['packaging', 'packaging.version', 'packaging.specifiers', 'packaging.requirements', 'typing_extensions', 'darkdetect'],
    hookspath=[],
    hooksconfig={},
    runtime_hooks=[],
    excludes=[],
    noarchive=False,
    optimize=0,
)
pyz = PYZ(a.pure)

exe = EXE(
    pyz,
    a.scripts,
    a.binaries,
    a.datas,
    [],
    name='FileSMPy',
    debug=False,
    bootloader_ignore_signals=False,
    strip=False,
    upx=True,
    upx_exclude=[],
    runtime_tmpdir=None,
    console=False,
    disable_windowed_traceback=False,
    argv_emulation=False,
    target_arch=None,
    codesign_identity=None,
    entitlements_file=None,
    icon=['c:\\Scripts\\FolderSizeManagerPy\\FolderSizeManagerPy 2 logo.ico'],
)

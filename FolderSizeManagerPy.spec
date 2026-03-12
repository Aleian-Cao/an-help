# -*- mode: python ; coding: utf-8 -*-


a = Analysis(
    ['C:\\Scripts\\FolderSizeManagerPy\\main_modern.py'],
    pathex=[],
    binaries=[],
    datas=[('C:\\Scripts\\FolderSizeManagerPy\\FolderSizeManagerPy_logo.ico', '.'), ('C:\\Scripts\\FolderSizeManagerPy\\.venv\\Lib\\site-packages\\customtkinter', 'customtkinter')],
    hiddenimports=['tkinter.filedialog', 'tkinter.messagebox'],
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
    name='FolderSizeManagerPy',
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
    icon=['C:\\Scripts\\FolderSizeManagerPy\\FolderSizeManagerPy_logo.ico'],
)

<#
.SYNOPSIS
    Menu quan ly va chay cac script ho tro cua An.
.DESCRIPTION
    Tu dong quet cac script .ps1 trong thu muc hien tai, hien thi thong tin va ho tro chay truc tiep.
#>

# Thiet lap encoding de hien thi tieng Viet (neu co)
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8

# Danh muc luu tru thong tin tuy chinh (Override hoac bo sung)
$ScriptCatalog = @{
    'Get-FolderSize.ps1' = @{
        Description = 'Quet dung luong thu muc, tim top file lon va xuat bao cao (MD/JSON).'
        Parameters  = '-Target [Path] -MaxDepth [int] -MinSizeGB [double] -TopCount [int] -ShowConsole -JsonOutput'
        Example     = '.\Get-FolderSize.ps1 -Target "D:\Data" -JsonOutput'
    }
    'get-tree.ps1' = @{
        Description = 'Tao cay thu muc va xuat ra dinh dang JSON, TXT hoac MD.'
        Parameters  = '-Path [Path] -t (TXT) -m (MD) -y (Move here)'
        Example     = '.\get-tree.ps1 -Path "C:\Projects" -m'
    }
}

function Get-ScriptList {
    # Lay tat ca file .ps1 trong thu muc hien tai, tru chinh script nay
    $currentScript = $MyInvocation.MyCommand.Name
    Get-ChildItem -Path $PSScriptRoot -Filter "*.ps1" | Where-Object { $_.Name -ne $currentScript }
}

function Get-ScriptInfo {
    param ([System.IO.FileInfo]$ScriptFile)
    
    $info = @{
        Name = $ScriptFile.Name
        Description = ""
        Parameters = ""
        Example = ""
    }

    # Uu tien lay tu Catalog
    if ($ScriptCatalog.ContainsKey($ScriptFile.Name)) {
        $catalogInfo = $ScriptCatalog[$ScriptFile.Name]
        $info.Description = $catalogInfo.Description
        $info.Parameters = $catalogInfo.Parameters
        $info.Example = $catalogInfo.Example
    } else {
        # Neu khong co trong Catalog, thu lay tu Get-Help
        try {
            # Dung -ErrorAction SilentlyContinue de tranh loi neu script ko co help chuan
            $help = Get-Help $ScriptFile.FullName -ErrorAction SilentlyContinue
            if ($help) {
                $info.Description = ($help.Synopsis -join " ").Trim()
                if (-not $info.Description) {
                    $info.Description = ($help.Description -join " ").Trim()
                }
            }
        } catch {
            $info.Description = "Khong co thong tin mo ta."
        }
    }

    if (-not $info.Description) {
        $info.Description = "Chua co mo ta."
    }

    return $info
}

function Show-Header {
    Clear-Host
    Write-Host "==========================================" -ForegroundColor Cyan
    Write-Host "      HE THONG SCRIPT HO TRO CUA AN      " -ForegroundColor Yellow
    Write-Host "==========================================" -ForegroundColor Cyan
    Write-Host ""
}

function Show-ScriptMenu {
    param ($Scripts)
    
    Show-Header
    Write-Host "Danh sach cac script hien co:" -ForegroundColor Green
    
    for ($i = 0; $i -lt $Scripts.Count; $i++) {
        $script = $Scripts[$i]
        $info = Get-ScriptInfo -ScriptFile $script
        # Cat ngan description neu qua dai de hien thi dep tren 1 dong
        $shortDesc = if ($info.Description.Length -gt 60) { $info.Description.Substring(0, 57) + "..." } else { $info.Description }
        
        Write-Host "$($i + 1). " -NoNewline -ForegroundColor White
        Write-Host "$($script.Name)" -NoNewline -ForegroundColor Cyan
        Write-Host " : $shortDesc" -ForegroundColor Gray
    }
    
    Write-Host ""
    Write-Host "Lua chon nhanh:" -ForegroundColor Yellow
    Write-Host "  [so]       : Chay script ngay" -ForegroundColor Gray
    Write-Host "  [so]-inf   : Xem thong tin/Help" -ForegroundColor Gray
    Write-Host "  [so]-p     : Chay voi tham so tuy chon" -ForegroundColor Gray
    Write-Host "  q          : Thoat" -ForegroundColor Gray
    Write-Host "  r          : Reload danh sach" -ForegroundColor Gray
    Write-Host ""
}

function Execute-Script {
    param (
        [System.IO.FileInfo]$ScriptFile,
        [string]$Params = ""
    )
    
    Write-Host "Dang chay script: $($ScriptFile.Name) $Params" -ForegroundColor Cyan
    try {
        # Su dung Invoke-Expression de chay script voi tham so string
        Invoke-Expression "& '$($ScriptFile.FullName)' $Params"
    } catch {
        Write-Error "Loi khi chay script: $_"
    }
    
    Write-Host ""
    Write-Host "Script da ket thuc. Nhan phim bat ky de tiep tuc..." -ForegroundColor DarkGray
    $null = $Host.UI.RawUI.ReadKey("NoEcho,IncludeKeyDown")
}

function Show-ScriptDetails {
    param ([System.IO.FileInfo]$ScriptFile)
    
    $info = Get-ScriptInfo -ScriptFile $ScriptFile
    
    Show-Header
    Write-Host "Chi tiet Script: " -NoNewline
    Write-Host "$($ScriptFile.Name)" -ForegroundColor Cyan
    Write-Host "Mo ta: " -NoNewline
    Write-Host "$($info.Description)" -ForegroundColor Gray
    if ($info.Parameters) {
        Write-Host "Tham so goi y: $($info.Parameters)" -ForegroundColor DarkGray
    }
    if ($info.Example) {
        Write-Host "Vi du: $($info.Example)" -ForegroundColor DarkGray
    }
    
    Write-Host ""
    Write-Host "--- NOI DUNG HELP (Get-Help -Full) ---" -ForegroundColor Yellow
    Get-Help $ScriptFile.FullName -Full | more
    
    Write-Host ""
    Write-Host "Nhan phim bat ky de quay lai menu..." -ForegroundColor DarkGray
    $null = $Host.UI.RawUI.ReadKey("NoEcho,IncludeKeyDown")
}

function Run-WithParams {
    param ([System.IO.FileInfo]$ScriptFile)
    
    $info = Get-ScriptInfo -ScriptFile $ScriptFile
    
    Show-Header
    Write-Host "Chay Script voi tham so: " -NoNewline
    Write-Host "$($ScriptFile.Name)" -ForegroundColor Cyan
    if ($info.Example) {
        Write-Host "Vi du: $($info.Example)" -ForegroundColor DarkGray
    }
    Write-Host ""
    Write-Host "Nhap tham so (nhan Enter de chay mac dinh):" -ForegroundColor Yellow
    $params = Read-Host "> $ ($ScriptFile.Name)"
    
    Execute-Script -ScriptFile $ScriptFile -Params $params
}

# --- Main Loop ---

while ($true) {
    $scripts = @(Get-ScriptList)
    Show-ScriptMenu -Scripts $scripts
    
    $input = Read-Host "Nhap lua chon (VD: 1, 1-inf, 1-p)"
    
    if ($input -eq 'q') {
        break
    } elseif ($input -eq 'r') {
        continue
    }
    
    # Regex de tach so va co (suffix)
    if ($input -match '^(\d+)(?:-(inf|p))?$') {
        $index = [int]$matches[1] - 1
        $suffix = $matches[2]
        
        if ($index -ge 0 -and $index -lt $scripts.Count) {
            $selectedScript = $scripts[$index]
            
            switch ($suffix) {
                'inf' { 
                    # Xem thong tin (-inf)
                    Show-ScriptDetails -ScriptFile $selectedScript 
                }
                'p' { 
                    # Chay voi tham so (-p)
                    Run-WithParams -ScriptFile $selectedScript 
                }
                default { 
                    # Chay ngay (mac dinh)
                    Execute-Script -ScriptFile $selectedScript 
                }
            }
        } else {
            Write-Warning "So thu tu khong ton tai. Vui long thu lai."
            Start-Sleep -Seconds 1
        }
    } else {
        Write-Warning "Lua chon khong hop le. Vui long thu lai."
        Start-Sleep -Seconds 1
    }
}

Clear-Host
Write-Host "Tam biet!" -ForegroundColor Cyan

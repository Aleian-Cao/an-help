<#
.SYNOPSIS
    Script quét dung lượng thư mục và tìm file lớn.
    Phù hợp cho IT Admin kiểm tra server, máy tính kỹ sư.

.DESCRIPTION
    - Tính toán dung lượng folder theo dạng cây (Tree view).
    - Tìm Top 50 file lớn nhất.
    - Xuất báo cáo ra định dạng Markdown (mặc định) và JSON (tùy chọn).
    - SỬA LỖI (V6): Bổ sung tính năng xuất file JSON cấu trúc dữ liệu để phục vụ Automation/Dashboard. Vẫn giữ nguyên cơ chế "Literal String" để tránh lỗi cú pháp.
    - CẬP NHẬT: Tự động mở báo cáo bằng Notepad++ và tự đóng Terminal sau khi hoàn thành.

.PARAMETER Target
    Đường dẫn thư mục cần quét. Mặc định là thư mục hiện tại.
.PARAMETER MaxDepth
    Độ sâu của cây thư mục muốn hiển thị. Mặc định: 5.
.PARAMETER MinSizeGB
    Ngưỡng dung lượng (GB) để hiển thị folder. Mặc định: 0.5 GB.
.PARAMETER TopCount
    Số lượng file lớn nhất cần liệt kê. Mặc định: 50.
.PARAMETER ShowConsole
    Hiển thị kết quả ra màn hình console (Mặc định: $false).
.PARAMETER JsonOutput
    Switch để bật tính năng xuất thêm file .json bên cạnh file .md.

.EXAMPLE
    .\Get-FolderSize.ps1 -Target "D:\Data" -JsonOutput
#>

param (
    [string]$Target = '.',
    [int]$MaxDepth = 10,
    [double]$MinSizeGB = 0.5,
    [int]$TopCount = 50,
    [switch]$ShowConsole = $false,
    [switch]$JsonOutput = $false
)

# --- CẤU HÌNH HỆ THỐNG ---
$ErrorActionPreference = 'SilentlyContinue'
$ReportFileName = 'DiskReport_Detail.md'
$ReportFile = Join-Path $env:TEMP $ReportFileName

# Biến toàn cục để chứa dữ liệu JSON (nếu được bật)
if ($JsonOutput) {
    $script:JsonData = @{
        Metadata = @{
            ScanTime = (Get-Date -Format 'yyyy-MM-dd HH:mm:ss')
            Target = ''
            User = $env:USERNAME
            RootSizeGB = 0
        }
        FolderStructure = @()
        TopFiles = @()
    }
}

# Hàm phụ trợ ghi log
function Write-Log {
    param (
        [string]$Content,
        [switch]$NoNewLine
    )
    if ($NoNewLine) {
        Add-Content -Path $ReportFile -Value $Content -NoNewline -Encoding UTF8
    } else {
        Add-Content -Path $ReportFile -Value $Content -Encoding UTF8
    }
    
    if ($ShowConsole) { Write-Host $Content }
}

# Xử lý đường dẫn
try {
    $ResolvedPath = (Resolve-Path $Target -ErrorAction Stop).Path
    if ($ResolvedPath.Length -gt 3 -and $ResolvedPath.EndsWith('\')) {
        $ResolvedPath = $ResolvedPath.Substring(0, $ResolvedPath.Length - 1)
    }
    
    # Cập nhật metadata cho JSON
    if ($JsonOutput) { $script:JsonData.Metadata.Target = $ResolvedPath }
}
catch {
    Write-Warning "Khong tim thay duong dan: $Target"
    exit
}

# --- HÀM 1: TÍNH DUNG LƯỢNG ---
function Get-FolderSizeFast {
    param ($Path)
    $measure = Get-ChildItem -Path $Path -File -Recurse -Force -ErrorAction SilentlyContinue | Measure-Object -Property Length -Sum
    if ($measure) { return $measure.Sum } else { return 0 }
}

# --- HÀM 2: VẼ CÂY THƯ MỤC ---
function Write-Tree {
    param (
        [string]$Path, 
        [int]$CurrentDepth, 
        [int]$LimitDepth, 
        [string]$Indent, 
        [bool]$IsLast
    )

    if ($CurrentDepth -gt $LimitDepth) { return }
    
    $statusMsg = 'Dang xu ly: {0}' -f $Path
    Write-Progress -Activity 'Dang phan tich cau truc' -Status $statusMsg

    $subFolders = Get-ChildItem -Path $Path -Directory -ErrorAction SilentlyContinue
    $folderList = @()

    foreach ($folder in $subFolders) {
        $size = Get-FolderSizeFast -Path $folder.FullName
        if ($size -ge ($MinSizeGB * 1GB)) {
            $folderList += [PSCustomObject]@{ Name = $folder.Name; FullName = $folder.FullName; Size = $size }
        }
    }

    $sortedList = $folderList | Sort-Object Size -Descending
    $count = $sortedList.Count
    $i = 0

    foreach ($item in $sortedList) {
        $i++
        $lastItem = ($i -eq $count)
        
        # Dùng ký tự Unicode Box Drawing để không bị lỗi bảng Markdown (Thay vì |, +--)
        $marker = if ($lastItem) { '└── ' } else { '├── ' }
        $sizeGB = [math]::Round($item.Size / 1GB, 2)
        
        # Ghi log Markdown dạng bảng
        # Thay thế khoảng trắng bằng &nbsp; để giữ cấu trúc thụt đầu dòng trong bảng Markdown
        # Thay thế ký tự dọc ASCII (|) bằng Unicode (│) nếu có trong Indent cũ
        $displayIndent = $Indent.Replace(' ', '&nbsp;').Replace('|', '│')
        
        # Định dạng cột Cấu trúc: Indent + Marker + Name
        $colTree = '{0}{1}**{2}**' -f $displayIndent, $marker, $item.Name
        
        # Định dạng dòng bảng: | Cấu trúc | Dung lượng | Đường dẫn |
        $line = '| {0} | {1} | {2} |' -f $colTree, $sizeGB, $item.FullName
        Write-Log -Content $line

        # THU THẬP DATA CHO JSON
        if ($JsonOutput) {
            $folderObj = @{
                Name = $item.Name
                Path = $item.FullName
                SizeGB = $sizeGB
                Depth = $CurrentDepth
            }
            $script:JsonData.FolderStructure += $folderObj
        }

        if ($lastItem) { $nextIndent = '    ' } else { $nextIndent = '│   ' }
        $newIndent = $Indent + $nextIndent

        Write-Tree -Path $item.FullName -CurrentDepth ($CurrentDepth + 1) -LimitDepth $LimitDepth -Indent $newIndent -IsLast $lastItem
    }
}

# --- HÀM 3: TÌM TOP FILE LỚN NHẤT ---
function Get-TopFiles {
    param ($Path, $Count)
    
    $msgConsole = 'Dang quet tim {0} file lon nhat...' -f $Count
    Write-Host $msgConsole -ForegroundColor Yellow
    
    Write-Log -Content ''
    
    $headerMsg = '### TOP {0} FILE LON NHAT TRONG: {1}' -f $Count, $Path
    Write-Log -Content $headerMsg
    
    Write-Log -Content '| Ten File | Dung Luong (GB) | Duong Dan |'
    Write-Log -Content '|---|---|---|'

    $topFiles = Get-ChildItem -Path $Path -File -Recurse -Force -ErrorAction SilentlyContinue | 
                Sort-Object Length -Descending | 
                Select-Object -First $Count

    foreach ($file in $topFiles) {
        $sizeGB = [math]::Round($file.Length / 1GB, 3)
        $boldWrapper = if ($file.Extension -match '\.(log|txt|iso|vhd|bak)$' -or $sizeGB -gt 5) { '**' } else { '' }
        
        # Ghi Markdown
        $line = '| {0}{1}{0} | {2} GB | {3} |' -f $boldWrapper, $file.Name, $sizeGB, $file.DirectoryName
        Write-Log -Content $line

        # THU THẬP DATA CHO JSON
        if ($JsonOutput) {
            $fileObj = @{
                Name = $file.Name
                SizeGB = $sizeGB
                Path = $file.FullName
                Directory = $file.DirectoryName
                Extension = $file.Extension
            }
            $script:JsonData.TopFiles += $fileObj
        }
    }
}

# --- MAIN EXECUTION ---
Clear-Host
$StartTime = Get-Date

Write-Host '=== CONG CU QUET DUNG LUONG O DIA ===' -ForegroundColor Cyan
Write-Host "Target: $ResolvedPath"
Write-Host "Cau hinh: Depth=$MaxDepth | MinSize=$MinSizeGB GB | TopFiles=$TopCount" -ForegroundColor DarkGray
if ($JsonOutput) {
    Write-Host "Che do: JSON Output [ON]" -ForegroundColor Green
}
Write-Host '-------------------------------------'

if (Test-Path $ReportFile) { Remove-Item $ReportFile -Force }

# Header báo cáo
Write-Log -Content '# BAO CAO CHI TIET DUNG LUONG'

$logTarget = '- **Target:** `{0}`' -f $ResolvedPath
Write-Log -Content $logTarget

$timeStr = Get-Date -Format 'yyyy-MM-dd HH:mm:ss'
$logTime = '- **Thoi gian quet:** {0}' -f $timeStr
Write-Log -Content $logTime

$logUser = '- **Nguoi thuc hien:** {0}' -f $env:USERNAME
Write-Log -Content $logUser

Write-Log -Content '----------------------------------------'

$logStruct = '### CAU TRUC THU MUC (Chi hien thi > {0} GB)' -f $MinSizeGB
Write-Log -Content $logStruct

# Khởi tạo Header Bảng Markdown
Write-Log -Content '| Cau truc | Dung luong (GB) | Duong dan |'
Write-Log -Content '| :--- | :---: | :--- |'

# 1. Tính tổng
Write-Host '[1/3] Dang tinh tong dung luong...' -ForegroundColor Green
$rootSize = Get-FolderSizeFast -Path $ResolvedPath
$rootSizeGB = [math]::Round($rootSize / 1GB, 2)

if ($JsonOutput) { $script:JsonData.Metadata.RootSizeGB = $rootSizeGB }

$logRoot = '| **{0}** | {1} | {2} |' -f $ResolvedPath, $rootSizeGB, $ResolvedPath
Write-Log -Content $logRoot

# 2. Vẽ cây
Write-Host '[2/3] Dang xay dung cay thu muc...' -ForegroundColor Green
Write-Tree -Path $ResolvedPath -CurrentDepth 1 -LimitDepth $MaxDepth -Indent '' -IsLast $true

# 3. Top Files
Write-Host '[3/3] Dang phan tich Top Files...' -ForegroundColor Green

$isRootDrive = ($ResolvedPath.Length -le 3)
if (-not $isRootDrive) {
    Get-TopFiles -Path $ResolvedPath -Count $TopCount
} else {
    Write-Log -Content ''
    $logSkip = '> **Luu y:** Da bo qua quet chi tiet file o dia goc ({0}).' -f $ResolvedPath
    Write-Log -Content $logSkip
    Write-Warning 'Bo qua quet chi tiet file vi dang quet o dia goc.'
}

# Footer
$EndTime = Get-Date
$Duration = New-TimeSpan -Start $StartTime -End $EndTime
Write-Log -Content ''
Write-Log -Content '---'

$logFooter = '*Scan completed in: {0} seconds*' -f $Duration.TotalSeconds
Write-Log -Content $logFooter

# XUẤT FILE JSON (NẾU ĐƯỢC BẬT)
if ($JsonOutput) {
    $JsonFileName = $ReportFileName.Replace('.md', '.json')
    $JsonFile = Join-Path $env:TEMP $JsonFileName
    
    Write-Host "Dang xuat file JSON: $JsonFileName" -ForegroundColor Yellow
    
    # Chuyển đổi sang JSON và lưu file
    # Dùng Depth 10 để đảm bảo không bị mất dữ liệu con
    $script:JsonData | ConvertTo-Json -Depth 10 | Set-Content -Path $JsonFile -Encoding UTF8
}

Write-Host "`n=== HOAN THANH ===" -ForegroundColor Cyan
Write-Host "Bao cao Markdown duoc luu tai: $ReportFile" -ForegroundColor Green

if ($JsonOutput) {
    Write-Host "Bao cao JSON duoc luu tai:     $JsonFile" -ForegroundColor Green
}

# -------------------------------------------------------------------
# TỰ ĐỘNG MỞ FILE VÀ ĐÓNG TERMINAL
# -------------------------------------------------------------------
Write-Host "`nDang mo bao cao..." -ForegroundColor Yellow

# Định nghĩa đường dẫn Notepad++ (Hỗ trợ cả bản 64-bit và 32-bit cho linh động các máy)
$nppPath = "C:\Program Files\Notepad++\notepad++.exe"
if (-not (Test-Path $nppPath)) {
    $nppPath = "C:\Program Files (x86)\Notepad++\notepad++.exe"
}

# Mở file
if (Test-Path $nppPath) {
    # Dùng toán tử & như bạn yêu cầu, ghép với đường dẫn động $ReportFile
    & $nppPath $ReportFile
} else {
    # Nếu máy tính không có Notepad++, mở bằng trình mặc định của Windows
    Write-Warning "Khong tim thay Notepad++. Mo bang ung dung mac dinh..."
    Invoke-Item $ReportFile
}

# Dừng 2 giây để đảm bảo Notepad++ kịp nhận lệnh mở file trước khi Terminal bị kill
Start-Sleep -Seconds 2

# Tự động tắt cửa sổ Terminal hiện tại
Stop-Process -Id $PID
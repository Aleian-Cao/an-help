<#
.SYNOPSIS
    Tạo cây thư mục và xuất ra JSON (mặc định), TXT hoặc Markdown.
    Phiên bản NO-BACKTICK (Fix lỗi cú pháp tuyệt đối).
#>

param (
    [Parameter(Position=0)]
    [string]$Path = ".",

    [Alias("txt")]
    [switch]$t,

    [Alias("md")]
    [switch]$m,

    [Alias("move","yes")]
    [switch]$y
)

# --- CẤU HÌNH ---
$OutputDirectory = "C:\Scripts\output"

# --- ĐỊNH NGHĨA KÝ TỰ VẼ CÂY (Dùng mã Hex an toàn) ---
$CornerStr = "$([char]0x2514)$([char]0x2500)$([char]0x2500) " # └── 
$CrossStr  = "$([char]0x251C)$([char]0x2500)$([char]0x2500) " # ├── 
$VertStr   = "$([char]0x2502)   "                             # │   
$EmptyStr  = "    "

# --- HÀM XỬ LÝ ---

function Get-TreeVisual {
    param (
        [string]$CurrentPath,
        [string]$Prefix = ""
    )
    
    $output = @()
    
    try {
        $items = Get-ChildItem -LiteralPath $CurrentPath -Force -ErrorAction SilentlyContinue | 
                 Sort-Object { $_.PSIsContainer } -Descending

        $count = $items.Count
        $i = 0

        foreach ($item in $items) {
            $i++
            $isLast = ($i -eq $count)
            $connector = if ($isLast) { $CornerStr } else { $CrossStr }
            
            $output += "$Prefix$connector$($item.Name)"

            if ($item.PSIsContainer) {
                $subPrefix = if ($isLast) { $EmptyStr } else { $VertStr }
                $output += Get-TreeVisual -CurrentPath $item.FullName -Prefix "$Prefix$subPrefix"
            }
        }
    }
    catch {
        $output += "$Prefix [Access Denied]"
    }
    return $output
}

function Get-TreeJson {
    param ([string]$CurrentPath)
    
    $node = [PSCustomObject]@{
        name = (Split-Path $CurrentPath -Leaf)
        type = "directory"
        children = @()
    }

    try {
        $items = Get-ChildItem -LiteralPath $CurrentPath -Force -ErrorAction SilentlyContinue

        foreach ($item in $items) {
            if ($item.PSIsContainer) {
                $node.children += Get-TreeJson -CurrentPath $item.FullName
            } else {
                $node.children += [PSCustomObject]@{
                    name = $item.Name
                    type = "file"
                }
            }
        }
    } catch {
        $node | Add-Member -MemberType NoteProperty -Name "error" -Value "Access Denied"
    }
    return $node
}

# --- LOGIC CHÍNH ---

# Xác định thư mục đích
if ($y) {
    $TargetDirectory = Get-Location
} else {
    $TargetDirectory = $OutputDirectory
}

# Tạo folder output nếu chưa có (và không phải là current path)
if (-not (Test-Path $TargetDirectory)) {
    New-Item -ItemType Directory -Path $TargetDirectory -Force | Out-Null
}

# Lấy đường dẫn tuyệt đối
$TargetFolderItem = Get-Item -Path $Path -ErrorAction Stop
$FullPath = $TargetFolderItem.FullName
$FolderName = $TargetFolderItem.Name

# Xác định các Mode cần xuất
$Modes = @()

if ($t) { $Modes += "TEXT" }
if ($m) { $Modes += "MARKDOWN" }

# Nếu không chọn gì cả, mặc định là JSON
if ($Modes.Count -eq 0) { $Modes += "JSON" }

# Timestamp dùng chung cho các file
$Timestamp = Get-Date -Format "yyyyMMdd_HHmmss"

# Cache nội dung cây visual để không phải quét lại nhiều lần nếu xuất cả TXT và MD
$TreeVisualCache = $null

foreach ($Mode in $Modes) {
    
    if ($Mode -eq "TEXT") {
        $Extension = "txt"
    } elseif ($Mode -eq "MARKDOWN") {
        $Extension = "md"
    } else {
        $Extension = "json"
    }

    $OutputFileName = "tree_${FolderName}_${Timestamp}.${Extension}"
    $OutputFilePath = Join-Path $TargetDirectory $OutputFileName

    Write-Host "Dang quet: $FullPath ($Mode) -> $OutputFilePath..." -ForegroundColor Cyan

    if ($Mode -eq "JSON") {
        $data = Get-TreeJson -CurrentPath $FullPath
        $jsonContent = $data | ConvertTo-Json -Depth 100
        $jsonContent | Out-File -FilePath $OutputFilePath -Encoding UTF8
    }
    else {
        # Nếu chưa có cache cây visual thì lấy
        if ($null -eq $TreeVisualCache) {
            $TreeVisualCache = Get-TreeVisual -CurrentPath $FullPath
        }

        if ($Mode -eq "MARKDOWN") {
            $mdContent = @()
            $mdContent += "# Tree Structure: $FolderName"
            $mdContent += ""
            $mdContent += '```text'
            $mdContent += $TreeVisualCache
            $mdContent += '```'
            
            $mdContent | Out-File -FilePath $OutputFilePath -Encoding UTF8
        } else {
            # TEXT
            $TreeVisualCache | Out-File -FilePath $OutputFilePath -Encoding UTF8
        }
    }

    Write-Output $OutputFilePath
}

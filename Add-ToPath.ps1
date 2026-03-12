# Add-ToPath.ps1
# Script tự động thêm thư mục hiện tại vào biến môi trường Path của người dùng (User Scope)
# Giúp chạy các script trong thư mục này từ bất kỳ đâu trong Command Prompt / PowerShell.

$TargetDir = $PSScriptRoot
$Scope = "User"

Write-Host "Dang kiem tra bien moi truong Path ($Scope)..." -ForegroundColor Cyan

# Lấy giá trị Path hiện tại
$CurrentPath = [Environment]::GetEnvironmentVariable("Path", $Scope)

# Tách chuỗi Path thành mảng để kiểm tra chính xác
$PathArray = $CurrentPath -split ';'

if ($PathArray -contains $TargetDir) {
    Write-Warning "Thu muc '$TargetDir' da ton tai trong Path ($Scope)."
    Write-Host "Khong can thuc hien thay doi nao." -ForegroundColor Green
}
else {
    Write-Host "Phat hien thu muc '$TargetDir' chua co trong Path." -ForegroundColor Yellow
    
    # Nối thêm thư mục vào Path
    # Xử lý dấu chấm phẩy thừa nếu có
    if ($CurrentPath.EndsWith(';')) {
        $NewPath = $CurrentPath + $TargetDir
    } else {
        $NewPath = $CurrentPath + ";" + $TargetDir
    }

    try {
        # Cập nhật biến môi trường
        [Environment]::SetEnvironmentVariable("Path", $NewPath, $Scope)
        
        Write-Host "---"
        Write-Host "THANH CONG: Da them '$TargetDir' vao Path ($Scope)." -ForegroundColor Green
        Write-Host "Luu y: Ban can khoi dong lai tat ca cua so Terminal/PowerShell de thay doi co hieu luc." -ForegroundColor Magenta
        Write-Host "Sau khi khoi dong lai, ban co the chay script bang ten truc tiep (vi du: Get-FolderSize) tu bat ky dau." -ForegroundColor Cyan
    }
    catch {
        Write-Error "Loi khi cap nhat Path: $_"
    }
}

# Tự động dừng để người dùng đọc thông báo nếu chạy bằng double-click
if ($Host.Name -eq "ConsoleHost") {
    Write-Host "`nNhan phim bat ky de thoat..."
    $null = $Host.UI.RawUI.ReadKey("NoEcho,IncludeKeyDown")
}

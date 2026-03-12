# Lessons Learned - Folder Size Manager App

## Architecture Decisions
- **GUI Framework:** Sử dụng **Windows Forms (System.Windows.Forms)** tích hợp trực tiếp trong PowerShell. Lý do: Đơn giản, dễ deploy, không cần cài đặt thêm runtime nặng nề như Python/Qt, tận dụng được logic PowerShell hiện có.
- **Packaging:** Sử dụng phương pháp **C# Wrapper (Embedded Resource)** để đóng gói PS1 thành EXE.
  - *Cơ chế:* Script PS1 được mã hóa Base64 và nhúng vào chuỗi string trong mã nguồn C#. Khi chạy EXE, nó giải mã ra file tạm và gọi `powershell.exe` để thực thi.
  - *Ưu điểm:* Tạo ra file EXE độc lập, không phụ thuộc vào module bên ngoài như PS2EXE, dễ dàng biên dịch trên mọi máy Windows có .NET Framework (có sẵn `csc.exe` hoặc qua PowerShell `Add-Type`).
- **Recycle Bin:** Sử dụng `[Microsoft.VisualBasic.FileIO.FileSystem]::DeleteFile` với option `SendToRecycleBin`.
- **WinRAR Integration:** Gọi trực tiếp `WinRAR.exe` qua command line với switch `-df` (delete files after archiving).

## Risks & Mitigations
- **Performance:** Quét thư mục lớn bằng PowerShell GUI có thể gây treo giao diện. Hiện tại chạy trên UI thread.
  - *Future Improvement:* Cần chuyển logic `Get-FolderSizeFast` sang `Start-Job` hoặc Runspace để không block UI.
- **Encoding:** Console output của wrapper có thể bị lỗi font tiếng Việt (như đã thấy trong log tạo shortcut).
  - *Mitigation:* GUI sử dụng Unicode nên hiển thị tốt. Console log chỉ để debug.

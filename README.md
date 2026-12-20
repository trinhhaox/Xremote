# Xremote

Điều khiển máy Mac, Windows hoặc Linux từ trình duyệt bất kỳ, qua Tailscale hoặc mạng LAN. Không cần tài khoản, không qua máy chủ trung gian.

**Xremote là bản sửa đổi của [TailRemote](https://github.com/LewisOrton/tailremote) do Lewis Orton phát triển.** Dự án này độc lập, không phải bản chính thức và không được tác giả gốc bảo trợ.

*Xremote is an independent, modified fork of TailRemote by Lewis Orton. It is not affiliated with or endorsed by the original author.*

## Khác gì bản gốc (từ 20/12/2026)

- Giao diện tiếng Việt cho trình xem web, ứng dụng macOS và Windows.
- Tên, biểu tượng, mã định danh và kênh cập nhật riêng trên macOS và trình xem web.
- Liên kết mã nguồn ngay trong trình xem web.

Bản Windows và Linux chưa đổi thương hiệu và vẫn trỏ tới kênh cập nhật của bản gốc, nên chưa được phát hành từ kho này.

## Cài trên macOS

Cần Apple Silicon, macOS 13 trở lên và Xcode Command Line Tools.

```sh
./tailrtc/scripts/build_mbedtls_min.sh
./macos/install.sh
open ~/Applications/Xremote.app
```

Cấp quyền **Ghi màn hình** và **Trợ năng**, rồi mở liên kết hoặc quét mã QR trong ứng dụng. Không chạy cùng lúc với TailRemote vì hai ứng dụng dùng chung cổng 7443 và 17581.

## An toàn

- **Tailscale:** mọi thiết bị trong tailnet truy cập được cổng 7443 đều điều khiển được máy. Hãy giới hạn bằng ACL.
- **Mạng trực tiếp:** dùng HTTP không mã hóa. Chỉ bật trong mạng tin cậy hoặc VPN.

Chi tiết: [SECURITY.md](SECURITY.md). Hướng dẫn phát triển: [docs/DEVELOPMENT.md](docs/DEVELOPMENT.md).

## Hỗ trợ

Zalo OA XOX: https://zalo.me/3972600953931944918

## Giấy phép

[GNU AGPL-3.0](LICENSE), giữ nguyên từ bản gốc. Bản quyền mã gốc thuộc Lewis Orton; xem thêm [THIRD_PARTY_LICENSES.md](THIRD_PARTY_LICENSES.md).

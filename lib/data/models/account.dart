/// Khớp bảng `tai_khoan` (MySQL) — client chỉ cần dữ liệu hiển thị, không giữ hash.
class Account {
  const Account({
    required this.id,
    required this.email,
    this.hoTen,
    required this.ngayTao,
    this.vaiTro = 'user',
  });

  final int id;
  final String email;
  final String? hoTen;
  final DateTime ngayTao;
  /// `user` | `admin` — từ backend (MySQL).
  final String vaiTro;

  factory Account.fromMap(Map<String, Object?> map) {
    final idRaw = map['id'];
    final ngayRaw = map['ngay_tao'];
    return Account(
      id: idRaw is int ? idRaw : int.parse('$idRaw'),
      email: map['email']! as String,
      hoTen: map['ho_ten'] as String?,
      ngayTao: DateTime.fromMillisecondsSinceEpoch(
        ngayRaw is int ? ngayRaw : int.parse('$ngayRaw'),
      ),
      vaiTro: () {
        final v = (map['vai_tro'] ?? map['vaiTro'] ?? 'user').toString().trim();
        return v.isEmpty ? 'user' : v;
      }(),
    );
  }

  factory Account.fromJson(Map<String, dynamic> json) {
    final idRaw = json['id'];
    final ngayRaw = json['ngay_tao'];
    final v = (json['vai_tro'] ?? json['vaiTro'] ?? 'user').toString().trim();
    return Account(
      id: idRaw is int ? idRaw : int.parse('$idRaw'),
      email: json['email']?.toString() ?? '',
      hoTen: json['ho_ten']?.toString(),
      ngayTao: DateTime.fromMillisecondsSinceEpoch(
        ngayRaw is int ? ngayRaw : int.parse('${ngayRaw ?? 0}'),
      ),
      vaiTro: v.isEmpty ? 'user' : v,
    );
  }
}

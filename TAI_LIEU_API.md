# Tài liệu API trong dự án `XemPhim` (The Editorial Stream)

Tài liệu này mô tả **các API mà code hiện đang gọi**, lấy trực tiếp từ source:

- `lib/data/repositories/vsmov_repository.dart`
- `lib/data/remote/vsmov_api_client.dart`
- `lib/data/remote/tmdb_api_client.dart`
- `lib/core/constants/api_constants.dart`

> Ghi chú: API phim chính là **VSMOV**. TMDB chỉ là **tùy chọn** để “làm giàu” metadata khi cấu hình key.

---

## 1) API VSMOV (phim)

- **Base URL mặc định**: `https://vsmov.com`
- **Cấu hình base URL** (khi chạy): `--dart-define=VSMOV_BASE=https://vsmov.com`
- **Client gọi API**: `VsmovApiClient.getJson()` (GET, nhận JSON object).

### 1.1. Vấn đề CORS trên Web và cách dự án xử lý

Trên Flutter Web, gọi thẳng tới VSMOV có thể bị chặn bởi CORS. Dự án có cơ chế:

- **Chế độ proxy/CORS**: `--dart-define=VSMOV_CORS_PROXY=...`
  - `auto` (mặc định): **thử gọi trực tiếp trước**, lỗi thì dùng proxy
  - `false` / `off`: **chỉ gọi trực tiếp**
  - `only` / `true`: **chỉ gọi proxy**
- **Proxy tùy chỉnh (ưu tiên cao nhất)**: `--dart-define=VSMOV_WEB_PROXY=https://YOUR-PROXY/?url=`
  - Dự án sẽ nối thêm URL API đã encode vào sau `?url=`
  - Hoặc dùng template: `https://.../{url}` (dự án thay `{url}` bằng URL đã encode)

### 1.2. Danh sách endpoint VSMOV đang dùng trong code

Các endpoint dưới đây đều được gọi từ `VsmovRepository` (bọc bởi cache/TTL/prefetch):

#### A) Trang chủ / phim mới

- **Phim mới cập nhật**
  - `GET /api/danh-sach/phim-moi-cap-nhat`
  - Dùng bởi: `fetchLatestMovies()` → trang chủ.

#### B) Danh sách phim (có phân trang)

- **Danh sách phim chung**
  - `GET /api/danh-sach`
  - Query đang dùng:
    - `page`: số trang (mặc định 1)
    - `limit`: số phần tử/trang (mặc định 24)
    - `type` (tùy chọn): ví dụ `single` (phim lẻ) / `series` (phim bộ)
    - **extra query từ môi trường**: `VSMOV_LIST_EXTRA_QUERY`
      - Chạy: `--dart-define=VSMOV_LIST_EXTRA_QUERY=key1=value1&key2=value2`
      - Code sẽ tách thành map và merge vào query (xem `ApiConstants.listExtraQueryParams`)

#### C) Tìm kiếm

- **Tìm kiếm phim**
  - `GET /api/tim-kiem`
  - Query:
    - `keyword`
    - `page`
    - `limit`
    - + extra query (nếu có) như mục (B)

#### D) Chi tiết phim + tập/nguồn phát

- **Chi tiết phim theo slug**
  - `GET /api/phim/{slug}`
  - Response được code kỳ vọng có:
    - `movie`: object
    - `episodes`: array (có thể nhiều)
  - Dùng bởi:
    - `fetchMovieDetail(slug)` (màn chi tiết phim)
    - `WatchController.load()` (màn xem phim – lấy embed links/tập từ detail)

#### E) Lọc theo thể loại/quốc gia

- **Danh sách thể loại**
  - `GET /api/the-loai`
- **Danh sách quốc gia**
  - `GET /api/quoc-gia`
- **Phim theo thể loại**
  - `GET /api/the-loai/{categorySlug}`
  - Query: `page`, `limit` (+ extra query nếu có)
- **Phim theo quốc gia**
  - `GET /api/quoc-gia/{countrySlug}`
  - Query: `page`, `limit` (+ extra query nếu có)

---

## 2) API TMDB (làm giàu metadata – tùy chọn)

TMDB chỉ được gọi khi có cấu hình:

- `--dart-define=TMDB_API_KEY=your_key`

Nếu không có key, dự án **không gọi TMDB** (giữ nguyên dữ liệu từ VSMOV).

### 2.1. Base URL và endpoint TMDB đang dùng

- **Base URL**: `https://api.themoviedb.org/3`
- **Endpoint** (tùy loại media):
  - `GET /movie/{id}`
  - `GET /tv/{id}`
- Query:
  - `api_key`: lấy từ `TMDB_API_KEY`
  - `append_to_response`:
    - TV: `credits,content_ratings`
    - Movie: `credits,release_dates`

### 2.2. Dữ liệu TMDB được dùng ở đâu

Trong `VsmovRepository.fetchMovieDetail()`:

- Nếu JSON chi tiết phim từ VSMOV có trường `tmdb` (chứa `id`, `type`), dự án sẽ gọi TMDB để:
  - Bổ sung/chuẩn hóa **diễn viên** (ảnh, vai)
  - Bổ sung nhãn/metadata khác (tùy parse trong `lib/data/parsing/tmdb_enrichment.dart`)

---

## 3) “API trong dự án lấy từ đâu?”

- **Danh sách endpoint & query**: đọc từ `lib/data/repositories/vsmov_repository.dart`
- **Cách gọi HTTP, cache, timeout, proxy web**: `lib/data/remote/vsmov_api_client.dart`
- **TMDB**: `lib/data/remote/tmdb_api_client.dart` + key trong `lib/core/constants/api_constants.dart`
- **Hướng dẫn chạy và các `dart-define`**: `HUONG_DAN_CHAY.md` + `README.md`


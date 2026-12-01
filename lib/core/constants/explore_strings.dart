abstract final class ExploreStrings {
  static const searchHint = 'Tìm sự kiện, địa điểm…';
  static const clearSearch = 'Xóa từ khóa';
  static const searchTooLong = 'Từ khóa tối đa 255 ký tự.';
  static const filters = 'Bộ lọc';
  static const clearFilters = 'Xóa bộ lọc';
  static const applyFilters = 'Áp dụng';
  static const status = 'Trạng thái';
  static const defaultStatus = 'Theo mặc định';
  static const fromDate = 'Từ ngày';
  static const toDate = 'Đến ngày';
  static const chooseDate = 'Chọn ngày';
  static const clearStartDate = 'Xóa ngày bắt đầu';
  static const clearEndDate = 'Xóa ngày kết thúc';
  static const invalidDateRange = 'Từ ngày phải trước hoặc bằng đến ngày.';

  static const upcoming = 'Sắp diễn ra';
  static const today = 'Hôm nay';
  static const tomorrow = 'Ngày mai';
  static const weekend = 'Cuối tuần';

  static const loading = 'Đang tải sự kiện';
  static const loadingMore = 'Đang tải thêm sự kiện';
  static const emptyTitle = 'Không có sự kiện phù hợp';
  static const emptyHint = 'Thử đổi từ khóa hoặc bộ lọc.';

  static String appliedFilters(String values) => 'Đang lọc theo $values';

  static String dateRange({String? from, String? to}) => switch ((from, to)) {
    (final String from, final String to) when from == to => from,
    (final String from, final String to) => '$from – $to',
    (final String from, _) => 'từ $from',
    (_, final String to) => 'đến $to',
    _ => '',
  };
}

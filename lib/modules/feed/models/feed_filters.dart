const Map<String, String> sizeChoices = {
  'XS': 'XS',
  'S': 'S',
  'M': 'M',
  'L': 'L',
  'XL': 'XL',
  'XXL': 'XXL',
  'ONE': 'One Size',
};

const Map<String, String> conditionChoices = {
  'new': 'Brand New',
  'very_good': 'Very Good',
  'good': 'Good',
  'fair': 'Fair',
};

const Map<String, String> offerChoices = {
  'barter': 'Open to swap',
  'top_up': 'Swap + top-up',
  'donate': 'Free to a good home',
};

const Map<String, String> sortChoices = {
  'new': 'Newest',
  'popular': 'Most liked',
  'oldest': 'Oldest',
};

class FeedFilters {
  final String q;
  final String sort;
  final Set<String> sizes;
  final Set<String> conditions;
  final Set<String> offers;

  const FeedFilters({
    this.q = '',
    this.sort = 'new',
    this.sizes = const {},
    this.conditions = const {},
    this.offers = const {},
  });

  /// Number of ticked options (shown as a badge on the filter button).
  int get activeCount => sizes.length + conditions.length + offers.length;

  /// Same rule as `has_filters` on the web (sort does not count).
  bool get hasFilters => q.isNotEmpty || activeCount > 0;

  FeedFilters copyWith({
    String? q,
    String? sort,
    Set<String>? sizes,
    Set<String>? conditions,
    Set<String>? offers,
  }) =>
      FeedFilters(
        q: q ?? this.q,
        sort: sort ?? this.sort,
        sizes: sizes ?? this.sizes,
        conditions: conditions ?? this.conditions,
        offers: offers ?? this.offers,
      );
}
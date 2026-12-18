/// Mechanic cache URL for live product prices and stock.
/// Set to an empty string (`''`) to disable live fetching and use bundled data only.

const productFeedUrl =
    'https://usemechanic.com/cache/889bf715-61bf-44ab-baa1-4b1eb4632a91';

/// When true, bundled products from brands not present in the live feed are
/// marked out of stock (`inStock = false`) so they are hidden from recommendations.
/// Set to false to keep bundled products for brands not yet in the live feed.
const showOnlyFeedBrands = true;

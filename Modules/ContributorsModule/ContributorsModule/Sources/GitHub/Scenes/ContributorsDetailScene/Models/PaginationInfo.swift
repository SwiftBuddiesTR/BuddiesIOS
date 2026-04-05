import Foundation

struct PaginationInfo {
    var totalCount: Int = 0
    var itemsPerPage: Int = 30
    var currentPage: Int = 0
    var isFetching: Bool = false
    
    /// GitHub's events API only serves the latest 300 events; asking past that returns 422.
    var maxItems: Int = 300

    var canLoadMore: Bool {
        guard !isFetching, currentPage * itemsPerPage < maxItems else { return false }
        return currentPage == 0 || totalCount >= (currentPage * itemsPerPage)
    }
    
    mutating func nextPage() {
        isFetching = true
        currentPage += 1
    }
    
    mutating func reset() {
        currentPage = 0
        totalCount = 0
        isFetching = false
    }
} 

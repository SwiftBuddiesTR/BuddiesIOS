import SwiftUI
import Learn
import Map
import Contributors
import Profile
import Localization

enum AppTab: Int, Identifiable {
    case learn = 0
    case map
    case profile
    case contributors
    
    var id: Int { rawValue }
}

struct TabFlowView: View {
    @State var selectedTab: AppTab = .learn
    
    var body: some View {
        TabView(selection: $selectedTab) {
            LearnView()
                .tabItem {
                    Image(systemName: "book")
                    L.tab_learn
                }
                .tag(AppTab.learn)
            
            MapView()
                .tabItem {
                    Image(systemName: "map")
                    L.tab_map
                }
                .tag(AppTab.map)
            
            ProfileView()
                .tabItem {
                    Image(systemName: "person.fill")
                    L.tab_profile
                }
                .tag(AppTab.profile)
            
            ContributorsView()
                .tabItem {
                    Image(systemName: "person.3")
                    L.tab_contributors
                }
                .tag(AppTab.contributors)
        }
    }
}

#Preview {
    TabFlowView()
}

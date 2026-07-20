import SwiftUI
import MapKit
import CoreLocation

/// 自宅位置の登録画面。地図を長押しするとその座標を自宅として `UserDefaults`（`@AppStorage`）に保存し、
/// アプリ再起動後も保持される。保存済みの自宅位置があれば表示時にピンとカメラ位置へ反映する。
///
/// `TemplateListView` のツールバーから `NavigationLink` で到達する。
struct HomeLocationSetupView: View {
    @AppStorage(HomeLocationStore.latitudeKey) private var homeLatitude: Double?
    @AppStorage(HomeLocationStore.longitudeKey) private var homeLongitude: Double?

    @State private var cameraPosition: MapCameraPosition
    @State private var homeCoordinate: CLLocationCoordinate2D?

    /// 保存済みの自宅位置が無いときのデフォルト表示領域（東京駅付近）。
    private static let defaultRegion = MKCoordinateRegion(
        center: CLLocationCoordinate2D(latitude: 35.6812, longitude: 139.7671),
        span: MKCoordinateSpan(latitudeDelta: 0.05, longitudeDelta: 0.05)
    )

    init() {
        _cameraPosition = State(initialValue: .region(Self.defaultRegion))
    }

    var body: some View {
        MapReader { proxy in
            Map(position: $cameraPosition) {
                if let homeCoordinate {
                    Marker("自宅", systemImage: "house.fill", coordinate: homeCoordinate)
                }
            }
            .simultaneousGesture(longPressToSetHomeGesture(proxy: proxy))
        }
        .safeAreaInset(edge: .bottom) {
            Text(homeCoordinate == nil ? "地図を長押しして自宅の位置を登録してください" : "自宅の位置を保存しました。長押しで変更できます")
                .font(.footnote)
                .multilineTextAlignment(.center)
                .padding()
                .frame(maxWidth: .infinity)
                .background(.thinMaterial)
        }
        .navigationTitle("自宅の位置")
        .onAppear(perform: restoreSavedHomeLocation)
    }

    /// 長押し（0.5秒）を検知し、指を離した位置を地図座標に変換して自宅として保存する。
    /// パン・ピンチ操作と共存させるため `simultaneousGesture` で追加する。
    private func longPressToSetHomeGesture(proxy: MapProxy) -> some Gesture {
        LongPressGesture(minimumDuration: 0.5)
            .sequenced(before: DragGesture(minimumDistance: 0, coordinateSpace: .local))
            .onEnded { value in
                guard case .second(true, let drag?) = value,
                      let coordinate = proxy.convert(drag.location, from: .local) else { return }
                setHome(coordinate)
            }
    }

    private func setHome(_ coordinate: CLLocationCoordinate2D) {
        homeCoordinate = coordinate
        homeLatitude = coordinate.latitude
        homeLongitude = coordinate.longitude
    }

    private func restoreSavedHomeLocation() {
        guard let homeLatitude, let homeLongitude else { return }
        let coordinate = CLLocationCoordinate2D(latitude: homeLatitude, longitude: homeLongitude)
        homeCoordinate = coordinate
        cameraPosition = .region(
            MKCoordinateRegion(center: coordinate, span: MKCoordinateSpan(latitudeDelta: 0.02, longitudeDelta: 0.02))
        )
    }
}

#Preview {
    HomeLocationSetupView()
}

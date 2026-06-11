//
//  ContentView.swift
//  PolaroidApp
//
//  Created by 陈义宇 on 2026/5/21.
//

import SwiftUI
import UIKit
import AVFoundation
import PhotosUI
import Combine

struct ContentView: View {
    @State private var selectedTab: AppTab = .home
    @State private var isShowingCamera = false
    @State private var photosByDate: [Date: [UIImage]] = [:]
    @State private var selectedDate = Date()
    @State private var weekStartDate = Date().startOfWeek
    @State private var weekSlideDirection = 1

    private let calendar = Calendar.current
    private let photoStore = PhotoStore()

    var body: some View {
        ZStack {
            Color(red: 0.965, green: 0.965, blue: 0.965)
                .ignoresSafeArea()

            VStack(spacing: 0) {
                switch selectedTab {
                case .home:
                    homeContent
                case .calendar:
                    CalendarView(
                        weekStartDate: weekStartDate,
                        slideDirection: weekSlideDirection,
                        moveWeek: moveCalendarWeek
                    )
                }

                Spacer(minLength: 18)

                bottomBar
                    .padding(.bottom, 18)
            }
            .padding(.horizontal, 12)
        }
        .fullScreenCover(isPresented: $isShowingCamera) {
            CameraScreen { image in
                addPhoto(image, to: selectedDate)
            }
                .ignoresSafeArea()
        }
        .task {
            loadSavedPhotos()
        }
    }

    private var homeContent: some View {
        VStack(spacing: 0) {
            header
                .padding(.top, 12)

            dateStrip
                .padding(.top, 18)

            collectionCard
                .padding(.top, 16)
        }
    }

    private var header: some View {
        HStack {
            Image("logo")
                .resizable()
                .scaledToFit()
                .frame(width: 146, height: 41)

            Spacer()
        }
        .padding(.horizontal, 10)
    }

    private var dateStrip: some View {
        ZStack {
            HStack(spacing: 9) {
                ForEach(weekDays) { item in
                    Button {
                        selectDate(item.date)
                    } label: {
                        DateCell(item: item)
                    }
                    .buttonStyle(.plain)
                }
            }
            .id(weekStartDate)
            .transition(
                .asymmetric(
                    insertion: .move(edge: weekSlideDirection > 0 ? .trailing : .leading).combined(with: .opacity),
                    removal: .move(edge: weekSlideDirection > 0 ? .leading : .trailing).combined(with: .opacity)
                )
            )
        }
        .frame(height: 78)
        .contentShape(Rectangle())
        .gesture(
            DragGesture(minimumDistance: 24)
                .onEnded { value in
                    if value.translation.width < -30 {
                        moveWeek(by: 1)
                    } else if value.translation.width > 30 {
                        moveWeek(by: -1)
                    }
                }
        )
    }

    private func selectDate(_ date: Date) {
        UIImpactFeedbackGenerator(style: .light).impactOccurred()

        withAnimation(.spring(response: 0.22, dampingFraction: 0.84)) {
            selectedDate = date
        }
    }

    private var weekDays: [DayItem] {
        (0..<7).compactMap { offset in
            guard let date = calendar.date(byAdding: .day, value: offset, to: weekStartDate) else {
                return nil
            }

            return DayItem(
                date: date,
                weekday: date.weekdayText,
                day: "\(calendar.component(.day, from: date))",
                isSelected: calendar.isDate(date, inSameDayAs: selectedDate),
                isToday: calendar.isDateInToday(date)
            )
        }
    }

    private func moveWeek(by offset: Int) {
        guard let newWeekStart = calendar.date(byAdding: .day, value: offset * 7, to: weekStartDate),
              let newSelectedDate = calendar.date(byAdding: .day, value: offset * 7, to: selectedDate) else {
            return
        }

        let currentWeekStart = Date().startOfWeek
        if offset > 0 && newWeekStart > currentWeekStart {
            return
        }

        UIImpactFeedbackGenerator(style: .soft).impactOccurred()
        weekSlideDirection = offset

        withAnimation(.easeInOut(duration: 0.34)) {
            weekStartDate = newWeekStart
            selectedDate = newSelectedDate
        }
    }

    private var collectionCard: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .top) {
                Image("Title")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 122, height: 58)

                Spacer()

                if !calendar.isDateInToday(selectedDate) {
                    Button {
                        returnToToday()
                    } label: {
                        Text("回今日")
                            .font(.system(size: 13, weight: .medium))
                            .foregroundStyle(Color(red: 0.78, green: 0.71, blue: 0.68))
                            .frame(width: 68, height: 28)
                            .overlay(
                                Capsule()
                                    .stroke(Color(red: 0.86, green: 0.80, blue: 0.77), lineWidth: 1.5)
                            )
                    }
                    .buttonStyle(.plain)
                    .transition(.opacity.combined(with: .scale(scale: 0.94)))
                }
            }

            DashedDivider()
                .stroke(
                    Color(red: 0.91, green: 0.88, blue: 0.86),
                    style: StrokeStyle(lineWidth: 1.2, lineCap: .round, dash: [5, 7])
                )
                .frame(height: 1)
                .padding(.top, 16)

            if selectedDatePhotos.isEmpty {
                Image("空状态")
                    .resizable()
                    .scaledToFit()
                    .frame(maxWidth: .infinity)
                    .padding(.top, 84)
                    .padding(.horizontal, 100)
            } else {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 14) {
                        ForEach(Array(selectedDatePhotos.enumerated()), id: \.offset) { _, image in
                            Image(uiImage: image)
                                .resizable()
                                .scaledToFill()
                                .frame(width: 128, height: 180)
                                .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                        }
                    }
                    .padding(.vertical, 4)
                }
                .padding(.top, 16)
            }

            Spacer(minLength: 0)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .padding(.top, 26)
        .padding(.horizontal, 23)
        .background(
            RoundedRectangle(cornerRadius: 28, style: .continuous)
                .fill(.white)
                .overlay(
                    RoundedRectangle(cornerRadius: 28, style: .continuous)
                        .stroke(Color(red: 0.90, green: 0.87, blue: 0.85), lineWidth: 1)
                )
        )
    }

    private func returnToToday() {
        let today = Date()
        let todayWeekStart = today.startOfWeek
        let direction = todayWeekStart >= weekStartDate ? 1 : -1

        UIImpactFeedbackGenerator(style: .light).impactOccurred()
        weekSlideDirection = direction

        withAnimation(.easeInOut(duration: 0.32)) {
            weekStartDate = todayWeekStart
            selectedDate = today
        }
    }

    private func moveCalendarWeek(by offset: Int) {
        moveWeek(by: offset)
    }

    private var selectedDateKey: Date {
        calendar.startOfDay(for: selectedDate)
    }

    private var selectedDatePhotos: [UIImage] {
        photosByDate[selectedDateKey] ?? []
    }

    private func addPhoto(_ image: UIImage, to date: Date) {
        let dateKey = calendar.startOfDay(for: date)
        withAnimation(.spring(response: 0.28, dampingFraction: 0.86)) {
            photosByDate[dateKey, default: []].append(image)
            selectedTab = .home
        }

        photoStore.save(image, for: dateKey)
    }

    private func loadSavedPhotos() {
        photosByDate = photoStore.loadPhotosByDate()
    }

    private var bottomBar: some View {
        HStack {
            TabIconButton(
                imageName: "home",
                isSelected: selectedTab == .home,
                imageSize: CGSize(width: 28, height: 28)
            ) {
                playTapFeedback()
                selectedTab = .home
            }

            Spacer()

            Button {
                playTapFeedback()
                isShowingCamera = true
            } label: {
                Image("Camera")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 24, height: 24)
                    .frame(width: 86, height: 58)
                    .background(
                        Capsule()
                            .fill(.black)
                    )
            }
            .buttonStyle(.plain)

            Spacer()

            TabIconButton(
                imageName: "Calendar",
                isSelected: selectedTab == .calendar,
                imageSize: CGSize(width: 28, height: 28)
            ) {
                playTapFeedback()
                selectedTab = .calendar
            }
        }
        .padding(.horizontal, 35)
    }

    private func playTapFeedback() {
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
    }
}

private enum AppTab {
    case home
    case calendar
}

private struct TabIconButton: View {
    let imageName: String
    let isSelected: Bool
    let imageSize: CGSize
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(imageName)
                .renderingMode(.template)
                .resizable()
                .scaledToFit()
                .foregroundStyle(isSelected ? .black : Color(red: 0.78, green: 0.78, blue: 0.78))
                .frame(width: imageSize.width, height: imageSize.height)
                .frame(width: 78, height: 52)
        }
        .buttonStyle(.plain)
        .contentShape(Rectangle())
    }
}

private struct DayItem: Identifiable {
    var id: Date { date }
    let date: Date
    let weekday: String
    let day: String
    var isSelected = false
    var isToday = false
}

private struct DateCell: View {
    let item: DayItem

    private var showsContainer: Bool {
        item.isSelected || item.isToday
    }

    private var weekdayText: String {
        item.isToday ? "今" : item.weekday
    }

    var body: some View {
        VStack(spacing: 4) {
            Text(weekdayText)
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(weekdayColor)

            Text(item.day)
                .font(.system(size: 14, weight: .bold))
                .foregroundStyle(dayColor)
                .frame(width: 39, height: 39)
                .background(
                    Circle()
                        .fill(circleColor)
                        .overlay(
                            Circle()
                                .stroke(circleStrokeColor, lineWidth: item.isSelected ? 1 : 0)
                        )
                )
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, showsContainer ? 7 : 0)
        .background(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(item.isSelected ? .white : .clear)
                .overlay(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .stroke(showsContainer ? Color(red: 0.91, green: 0.91, blue: 0.91) : .clear, lineWidth: 1)
                )
                .shadow(color: item.isSelected ? .black.opacity(0.04) : .clear, radius: 6, y: 2)
        )
    }

    private var weekdayColor: Color {
        if item.isSelected || item.isToday {
            return .black
        }
        return Color(red: 0.72, green: 0.72, blue: 0.72)
    }

    private var dayColor: Color {
        if item.isSelected || item.isToday {
            return .black
        }
        return Color(red: 0.64, green: 0.64, blue: 0.64)
    }

    private var circleColor: Color {
        if item.isSelected || item.isToday {
            return Color(red: 0.925, green: 0.925, blue: 0.925)
        }
        return Color(red: 0.925, green: 0.925, blue: 0.925)
    }

    private var circleStrokeColor: Color {
        item.isSelected ? Color(red: 0.90, green: 0.90, blue: 0.90) : .clear
    }
}

private struct DashedDivider: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.minX, y: rect.midY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.midY))
        return path
    }
}

extension Date {
    var startOfWeek: Date {
        let calendar = Calendar.current
        let startOfDay = calendar.startOfDay(for: self)
        let weekday = calendar.component(.weekday, from: startOfDay)
        let daysFromMonday = (weekday + 5) % 7
        return calendar.date(byAdding: .day, value: -daysFromMonday, to: startOfDay) ?? startOfDay
    }

    var weekdayText: String {
        let index = Calendar.current.component(.weekday, from: self)
        return ["日", "一", "二", "三", "四", "五", "六"][index - 1]
    }

    var monthDayText: String {
        let calendar = Calendar.current
        let month = calendar.component(.month, from: self)
        let day = calendar.component(.day, from: self)
        return String(format: "%02d.%02d", month, day)
    }
}

private struct CameraScreen: View {
    let onPhotoCaptured: (UIImage) -> Void
    @Environment(\.dismiss) private var dismiss
    @StateObject private var camera = CameraModel()
    @State private var selectedPhoto: PhotosPickerItem?

    var body: some View {
        ZStack {
            Color(red: 0.965, green: 0.955, blue: 0.935)
                .ignoresSafeArea()

            VStack(spacing: 0) {
                viewfinder
                    .padding(.horizontal, 8)
                    .padding(.top, 59)

                lensPicker
                    .padding(.top, 18)

                Spacer(minLength: 40)

                controls
                    .padding(.horizontal, 45)
                    .padding(.bottom, 84)
            }
        }
        .task {
            await camera.start()
        }
        .onDisappear {
            camera.stop()
        }
        .onChange(of: selectedPhoto) { _, newItem in
            Task {
                if let data = try? await newItem?.loadTransferable(type: Data.self),
                   let uiImage = UIImage(data: data) {
                    onPhotoCaptured(uiImage)
                    dismiss()
                }
            }
        }
    }

    private var viewfinder: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 26, style: .continuous)
                .fill(Color(red: 0.88, green: 0.87, blue: 0.84))

            if camera.isReady {
                CameraPreview(session: camera.session)
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
        .aspectRatio(0.673, contentMode: .fit)
    }

    private var lensPicker: some View {
        HStack(spacing: 12) {
            ForEach(camera.availableLenses) { lens in
                Button {
                    playTapFeedback()
                    camera.switchLens(to: lens)
                } label: {
                    Text(lens.title)
                        .font(.system(size: 15, weight: .semibold, design: .rounded))
                        .foregroundStyle(camera.selectedLens == lens ? Color.white : Color.black.opacity(0.72))
                        .frame(width: 44, height: 44)
                        .background {
                            Circle()
                                .fill(camera.selectedLens == lens ? Color.black.opacity(0.84) : Color.white.opacity(0.86))
                        }
                }
                .buttonStyle(.plain)
                .disabled(!camera.isReady)
            }
        }
        .opacity(camera.availableLenses.count > 1 ? 1 : 0)
        .animation(.snappy(duration: 0.2), value: camera.availableLenses)
        .animation(.snappy(duration: 0.2), value: camera.selectedLens)
    }

    private var controls: some View {
        HStack {
            Button {
                playTapFeedback()
                dismiss()
            } label: {
                Image("Close")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 54, height: 54)
            }

            Spacer()

            Button {
                playTapFeedback()
                camera.capture { image in
                    onPhotoCaptured(image)
                    dismiss()
                }
            } label: {
                Image("TakePhoto")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 78, height: 78)
            }
            .disabled(!camera.isReady)
            .opacity(camera.isReady ? 1 : 0.55)

            Spacer()

            PhotosPicker(selection: $selectedPhoto, matching: .images) {
                Image("Album")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 54, height: 54)
            }
            .simultaneousGesture(
                TapGesture().onEnded {
                    playTapFeedback()
                }
            )
        }
    }

    private func playTapFeedback() {
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
    }
}

private struct CameraPreview: UIViewRepresentable {
    let session: AVCaptureSession

    func makeUIView(context: Context) -> PreviewView {
        let view = PreviewView()
        view.previewLayer.session = session
        view.previewLayer.videoGravity = .resizeAspectFill
        return view
    }

    func updateUIView(_ uiView: PreviewView, context: Context) {
    }
}

private final class PreviewView: UIView {
    override class var layerClass: AnyClass {
        AVCaptureVideoPreviewLayer.self
    }

    var previewLayer: AVCaptureVideoPreviewLayer {
        layer as! AVCaptureVideoPreviewLayer
    }
}

private struct CameraLens: Identifiable, Equatable {
    let id: String
    let title: String
    let deviceType: AVCaptureDevice.DeviceType

    static let ultraWide = CameraLens(id: "ultra-wide", title: ".5", deviceType: .builtInUltraWideCamera)
    static let wide = CameraLens(id: "wide", title: "1x", deviceType: .builtInWideAngleCamera)
    static let telephoto = CameraLens(id: "telephoto", title: "2", deviceType: .builtInTelephotoCamera)
}

private final class CameraModel: NSObject, ObservableObject {
    let session = AVCaptureSession()
    @Published private(set) var isReady = false
    @Published private(set) var statusText = "正在打开相机"
    @Published private(set) var availableLenses: [CameraLens] = [.wide]
    @Published private(set) var selectedLens: CameraLens = .wide

    private let output = AVCapturePhotoOutput()
    private let queue = DispatchQueue(label: "PolaroidApp.CameraSession")
    private var activeInput: AVCaptureDeviceInput?
    private var activeDevice: AVCaptureDevice?
    private var captureCompletion: ((UIImage) -> Void)?

    func start() async {
        switch AVCaptureDevice.authorizationStatus(for: .video) {
        case .authorized:
            configureAndStart()
        case .notDetermined:
            let granted = await AVCaptureDevice.requestAccess(for: .video)
            if granted {
                configureAndStart()
            } else {
                statusText = "没有相机权限"
            }
        case .denied, .restricted:
            statusText = "没有相机权限"
        @unknown default:
            statusText = "无法访问相机"
        }
    }

    func stop() {
        queue.async { [session] in
            if session.isRunning {
                session.stopRunning()
            }
        }
    }

    func capture(completion: @escaping (UIImage) -> Void) {
        captureCompletion = completion
        let settings = AVCapturePhotoSettings()
        output.capturePhoto(with: settings, delegate: self)
    }

    func switchLens(to lens: CameraLens) {
        guard lens != selectedLens else { return }

        queue.async { [weak self] in
            guard let self else { return }
            self.apply(lens)
        }
    }

    private func configureAndStart() {
        queue.async { [weak self] in
            guard let self else { return }
            guard let device = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .back) else {
                DispatchQueue.main.async {
                    self.statusText = "当前设备没有可用相机"
                }
                return
            }

            do {
                let input = try AVCaptureDeviceInput(device: device)
                self.session.beginConfiguration()
                self.session.sessionPreset = .photo

                if self.session.canAddInput(input) {
                    self.session.addInput(input)
                    self.activeInput = input
                    self.activeDevice = device
                }

                if self.session.canAddOutput(self.output) {
                    self.session.addOutput(self.output)
                }

                self.session.commitConfiguration()
                let availableLenses = self.discoverAvailableLenses()
                self.apply(.wide)
                self.session.startRunning()

                DispatchQueue.main.async {
                    self.availableLenses = availableLenses
                    self.isReady = true
                    self.statusText = ""
                }
            } catch {
                DispatchQueue.main.async {
                    self.statusText = "相机启动失败"
                }
            }
        }
    }

    private func discoverAvailableLenses() -> [CameraLens] {
        var lenses: [CameraLens] = []

        if AVCaptureDevice.default(.builtInUltraWideCamera, for: .video, position: .back) != nil {
            lenses.append(.ultraWide)
        }

        lenses.append(.wide)

        if AVCaptureDevice.default(.builtInTelephotoCamera, for: .video, position: .back) != nil {
            lenses.append(.telephoto)
        }

        return lenses
    }

    private func apply(_ lens: CameraLens) {
        guard availableLenses.contains(lens),
              let device = AVCaptureDevice.default(lens.deviceType, for: .video, position: .back) else {
            return
        }

        do {
            if activeDevice?.uniqueID != device.uniqueID {
                let input = try AVCaptureDeviceInput(device: device)
                session.beginConfiguration()

                if let activeInput {
                    session.removeInput(activeInput)
                }

                if session.canAddInput(input) {
                    session.addInput(input)
                    activeInput = input
                    activeDevice = device
                }

                session.commitConfiguration()
            }

            DispatchQueue.main.async {
                self.selectedLens = lens
            }
        } catch {
            DispatchQueue.main.async {
                self.statusText = "焦段切换失败"
            }
        }
    }
}

extension CameraModel: AVCapturePhotoCaptureDelegate {
    func photoOutput(
        _ output: AVCapturePhotoOutput,
        didFinishProcessingPhoto photo: AVCapturePhoto,
        error: Error?
    ) {
        guard error == nil,
              let data = photo.fileDataRepresentation(),
              let image = UIImage(data: data) else {
            return
        }

        DispatchQueue.main.async {
            self.captureCompletion?(image)
            self.captureCompletion = nil
        }
    }
}

#Preview {
    ContentView()
}

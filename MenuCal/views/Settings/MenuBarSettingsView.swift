//
//  MenuBarSettingsView.swift
//  MenuCal
//
//  Created by gp on 2026/6/8.
//

import SwiftUI

struct MenuBarSettingsView: View {
    @Environment(SettingsStore.self) private var store

    var body: some View {
        @Bindable var store = store
        let previewDate = Date.now
        let previewSegments = MenuBarLabelBuilder.segments(
            for: store.menuBar,
            date: previewDate,
            uses24HourTime: store.uses24HourTime,
            showsAMPM: store.showsAMPM
        )

        List {
            Section {
                HStack {
                    Spacer()
                    Image(nsImage: MenuBarIconImage.label(previewSegments))
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background(
                            Capsule()
                                .fill(Color.primary.opacity(0.07))
                        )
                        .overlay {
                            Capsule()
                                .strokeBorder(Color.primary.opacity(0.08), lineWidth: 0.75)
                        }
                    Spacer()
                }
                .padding(.vertical, 4)
            } header: {
                Text("菜单栏预览")
            }

            Section {
                HStack(spacing: 8) {
                    ForEach(MenuBarIconStyle.allCases) { style in
                        let isSelected = store.menuBar.iconStyle == style
                        let shape = RoundedRectangle(cornerRadius: 8, style: .continuous)

                        Button {
                            store.menuBar.iconStyle = style
                        } label: {
                            VStack(spacing: 6) {
                                iconPreview(style, date: previewDate)
                                    .frame(height: 20)

                                Text(style.displayName)
                                    .font(.system(size: 10.5, weight: isSelected ? .semibold : .regular))
                                    .foregroundStyle(isSelected ? Color.accentColor : .secondary)
                                    .lineLimit(1)
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 8)
                            .background(
                                isSelected ? Color.accentColor.opacity(0.12) : Color.primary.opacity(0.04),
                                in: shape
                            )
                            .overlay {
                                shape.strokeBorder(
                                    isSelected ? Color.accentColor.opacity(0.65) : Color.primary.opacity(0.07),
                                    lineWidth: isSelected ? 1.25 : 0.75
                                )
                            }
                            .contentShape(shape)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.vertical, 2)
                .disabled(!isIconEnabled)
                .opacity(isIconEnabled ? 1 : 0.5)
            } header: {
                Text("图标样式")
            } footer: {
                if !isIconEnabled {
                    Text("启用下方“图标”后可在菜单栏显示自定义日历图标。")
                        .foregroundStyle(.secondary)
                }
            }

            Section {
                ForEach($store.menuBar.items) { $item in
                    HStack(spacing: 12) {
                        Toggle(item.component.displayName, isOn: $item.isEnabled)
                            .toggleStyle(.checkbox)

                        Spacer()

                        Image(systemName: "line.3.horizontal")
                            .foregroundStyle(.tertiary)
                            .help("拖动调整顺序")
                    }
                    .padding(.vertical, 2)
                }
                .onMove { source, destination in
                    store.menuBar.items.move(fromOffsets: source, toOffset: destination)
                }
            } header: {
                Text("显示内容")
            } footer: {
                Text("勾选要在菜单栏显示的内容，拖动可调整顺序。")
                    .foregroundStyle(.secondary)
            }

            Section {
                Toggle("显示秒", isOn: $store.menuBar.showSeconds)
                    .disabled(!isTimeEnabled)
                    .opacity(isTimeEnabled ? 1 : 0.55)
            } header: {
                Text("时间")
            } footer: {
                if !isTimeEnabled {
                    Text("启用“时间”后可显示秒数。")
                        .foregroundStyle(.secondary)
                }
            }
        }
        .listStyle(.inset)
    }

    @ViewBuilder
    private func iconPreview(_ style: MenuBarIconStyle, date: Date) -> some View {
        if let systemName = MenuBarLabelBuilder.iconSystemName(for: style, date: date) {
            Image(systemName: systemName)
                .font(.system(size: 16))
        } else if let glyph = MenuBarLabelBuilder.iconGlyph(for: style, date: date) {
            Image(nsImage: MenuBarIconImage.glyphImage(for: glyph))
        }
    }

    private var isIconEnabled: Bool {
        store.menuBar.items.contains { $0.component == .icon && $0.isEnabled }
    }

    private var isTimeEnabled: Bool {
        store.menuBar.items.contains { $0.component == .time && $0.isEnabled }
    }
}

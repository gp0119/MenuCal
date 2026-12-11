//
//  GeneralSettingsView.swift
//  MenuCal
//
//  Created by gp on 2026/6/8.
//

import ServiceManagement
import SwiftUI

struct GeneralSettingsView: View {
    @Environment(\.scenePhase) private var scenePhase
    @Environment(SettingsStore.self) private var store
    @State private var loginItemStatus = SMAppService.mainApp.status
    @State private var errorMessage: String?

    var body: some View {
        @Bindable var store = store

        Form {
            Section("外观") {
                Picker("模式", selection: $store.appearance) {
                    ForEach(AppAppearance.allCases) { appearance in
                        Text(appearance.title)
                            .tag(appearance)
                    }
                }
                .pickerStyle(.segmented)
                Toggle("日历弹窗随背景变色", isOn: $store.usesTranslucentCalendarBackground)
            }

            Section {
                Toggle("登录时自动启动", isOn: launchAtLoginBinding)
            } header: {
                Text("启动")
            } footer: {
                if loginItemStatus == .requiresApproval {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("需要在系统设置中允许 MenuCal 登录时启动。")
                        Button("打开登录项设置") {
                            SMAppService.openSystemSettingsLoginItems()
                        }
                    }
                }
            }

            Section("时间格式") {
                Toggle("使用 24 小时制", isOn: $store.uses24HourTime)
                Toggle("显示上午/下午", isOn: $store.showsAMPM)
                    .disabled(store.uses24HourTime)
                    .opacity(store.uses24HourTime ? 0.55 : 1)
            }

            Section {
                Toggle("记住上次展示时间", isOn: $store.remembersLastDisplayedDate)
                Toggle("显示周数", isOn: $store.showsWeekNumbers)
            } header: {
                Text("日历行为")
            } footer: {
                Text("关闭“记住上次展示时间”后，重新打开日历弹窗会自动回到今天。")
                    .foregroundStyle(.secondary)
            }
        }
        .formStyle(.grouped)
        .onAppear(perform: refreshLoginItemStatus)
        .onChange(of: scenePhase) { _, newPhase in
            if newPhase == .active {
                refreshLoginItemStatus()
            }
        }
        .alert("无法更新开机启动设置", isPresented: errorAlertBinding) {
            Button("确定", role: .cancel) {}
        } message: {
            Text(errorMessage ?? "")
        }
    }

    private var launchAtLoginBinding: Binding<Bool> {
        Binding(
            get: {
                loginItemStatus == .enabled || loginItemStatus == .requiresApproval
            },
            set: updateLaunchAtLogin
        )
    }

    private var errorAlertBinding: Binding<Bool> {
        Binding(
            get: { errorMessage != nil },
            set: { isPresented in
                if !isPresented {
                    errorMessage = nil
                }
            }
        )
    }

    private func updateLaunchAtLogin(_ isEnabled: Bool) {
        do {
            if isEnabled {
                try SMAppService.mainApp.register()
            } else {
                try SMAppService.mainApp.unregister()
            }
        } catch {
            errorMessage = error.localizedDescription
        }

        refreshLoginItemStatus()
    }

    private func refreshLoginItemStatus() {
        loginItemStatus = SMAppService.mainApp.status
    }
}

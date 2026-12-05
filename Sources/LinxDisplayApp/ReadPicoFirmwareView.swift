import AppKit
import LinxDisplayCore
import SwiftUI

/// 小纸 Pico 固件更新引导页。刷写 / 备份 / 全新安装请在 XHFO.NET 完成；
/// 多屏灵犀只负责资料管理与控制台推送。
struct ReadPicoFirmwareView: View {
    private let onBusyChange: ((Bool) -> Void)?

    init(onBusyChange: ((Bool) -> Void)? = nil,
         discoverSerialPorts: (() -> [ESPSerialPort])? = nil,
         usbRecovery: ReadPicoFirmwareUSBRecovery? = nil) {
        self.onBusyChange = onBusyChange
        _ = discoverSerialPorts
        _ = usbRecovery
    }

    var body: some View {
        GroupBox {
            VStack(alignment: .leading, spacing: 18) {
                Text("固件更新").font(.title2.weight(.semibold))
                Text("固件刷写、备份与全新安装请在 XHFO.NET 固件工具中完成。多屏灵犀负责图书、字体、笔记、应用、画板与控制台推送。")
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)

                Divider()

                VStack(alignment: .leading, spacing: 10) {
                    Label("本软件可继续使用", systemImage: "checkmark.circle")
                        .font(.body.weight(.medium))
                    Text("资料管理、TF 应用、灵犀画板、图片锁屏与桌面控制台推送。升级固件后回到这里继续同步即可。")
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }

                VStack(alignment: .leading, spacing: 10) {
                    Label("请前往官网完成", systemImage: "arrow.up.right.square")
                        .font(.body.weight(.medium))
                    Text("USB 刷写、设备备份与恢复、分区不匹配时的首次全新安装。")
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }

                Button {
                    NSWorkspace.shared.open(PicoProjectResources.firmwareURL)
                } label: {
                    Label("在 XHFO.NET 打开固件刷写", systemImage: "safari")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
                .help("在浏览器打开 XHFO.NET；不会在多屏灵犀内刷写固件。")

                Link("打开 XHFO.NET 首页", destination: PicoProjectResources.websiteURL)
                    .font(.callout)
            }
            .padding(12)
            .frame(maxWidth: 560, alignment: .leading)
        } label: {
            Label("小纸 Pico · 固件更新", systemImage: "arrow.up.right.square")
        }
        .onAppear { onBusyChange?(false) }
    }
}

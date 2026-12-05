import Foundation

/// 小纸 Pico 官网与固件工具入口。刷写、备份与全新安装已外置到 XHFO.NET。
public enum PicoProjectResources {
    public static let productName = "小纸 Pico"
    public static let websiteURL = URL(string: "https://xhfo.net/")!
    /// 固件刷写工具入口；后续若有更精确深链，只改此处。
    public static let firmwareURL = URL(string: "https://xhfo.net/")!
}

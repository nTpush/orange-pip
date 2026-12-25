import SwiftUI

/// 审核基础页共用样式
private struct LegalRow: View {
    let title: String
    let text: String

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(AppFont.round(16))
                .foregroundStyle(Palette.text)
            Text(text)
                .font(.system(size: 13))
                .lineSpacing(4)
                .foregroundStyle(Palette.secondary)
        }
        .padding(.vertical, 6)
    }
}

struct PrivacyPolicyView: View {
    var body: some View {
        List {
            Section {
                VStack(alignment: .leading, spacing: 8) {
                    Label("隐私政策", systemImage: "hand.raised.fill")
                        .font(AppFont.round(20))
                        .foregroundStyle(Palette.color("moss"))
                    Text("生效日期：2026 年 12 月 24 日")
                        .font(.system(size: 12))
                        .foregroundStyle(Palette.secondary)
                    Text("小橙搭子是一款完全离线的本机应用。我们不收集、不上传、不共享你的任何个人信息。")
                        .font(.system(size: 13))
                        .lineSpacing(4)
                        .foregroundStyle(Palette.secondary)
                }
                .padding(.vertical, 6)
            }

            Section("一、我们收集什么") {
                LegalRow(title: "不收集个人信息",
                         text: "本应用没有账号、注册或登录，不收集姓名、手机号、邮箱、位置、通讯录或设备标识符，也不做用户画像与行为追踪。")
                LegalRow(title: "无网络与第三方服务",
                         text: "应用不发起任何网络请求，不含广告、分析、崩溃上报或第三方 SDK，不接入云端服务，也不包含外部网页链接。")
            }

            Section("二、保存在本机的信息") {
                LegalRow(title: "你主动记录的内容",
                         text: "重要日子、时间胶囊、按天安排、决定记录、10K 跑步成绩与目标设置，均通过 SwiftData 保存在当前设备的本地数据库中。目标与显示开关保存在本机偏好设置中。")
                LegalRow(title: "示例内容",
                         text: "首次打开会载入一份示例内容，便于了解界面。你可以选择清空一次；清空后不会再载入示例，也不会再次提示。")
            }

            Section("三、设备权限的使用") {
                LegalRow(title: "本地通知",
                         text: "仅在你为某个日子开启提醒后，由系统在本机当天早上 9 点发送本地通知。通知内容不会上传，可随时在系统「设置」中关闭。")
                LegalRow(title: "系统日历",
                         text: "仅在你主动点击同步后，把已开启的事件写入系统日历，便于统一查看。可随时在系统「设置」中撤销日历权限。")
                LegalRow(title: "照片（仅添加）",
                         text: "仅在你点击「保存到相册」时，把年度色卡图片写入相册。应用只申请添加权限，不读取相册中的其他照片。")
            }

            Section("四、如何管理与删除数据") {
                LegalRow(title: "导出与恢复",
                         text: "在「设置 › 把小橙的记事本带走」中，可将本机数据导出为 JSON 文件自行保存，也可从 JSON 备份恢复。备份文件由你自行保管，不经过任何服务器。")
                LegalRow(title: "抹除全部数据",
                         text: "在「设置 › 抹除全部本地数据」中，可一键删除本应用在本机保存的全部数据，以及本应用写入系统日历的日程。卸载应用同样会移除本机数据。")
            }

            Section("五、儿童与其他说明") {
                LegalRow(title: "儿童隐私",
                         text: "本应用不面向 13 岁以下儿童，也不知情收集任何儿童个人信息。")
                LegalRow(title: "政策变更与联系",
                         text: "若本政策随版本更新而调整，将在应用内同步更新本页面。如有疑问，可通过 App Store 商品页的开发者支持渠道联系。")
            }
        }
        .navigationTitle("隐私政策")
        .navigationBarTitleDisplayMode(.inline)
    }
}

struct TermsView: View {
    var body: some View {
        List {
            Section {
                VStack(alignment: .leading, spacing: 8) {
                    Label("使用条款", systemImage: "doc.text.fill")
                        .font(AppFont.round(20))
                        .foregroundStyle(Palette.color("ink"))
                    Text("生效日期：2026 年 12 月 24 日")
                        .font(.system(size: 12))
                        .foregroundStyle(Palette.secondary)
                    Text("使用「小橙搭子」，即表示你同意以下条款。")
                        .font(.system(size: 13))
                        .lineSpacing(4)
                        .foregroundStyle(Palette.secondary)
                }
                .padding(.vertical, 6)
            }

            Section("服务说明") {
                LegalRow(title: "离线单机工具",
                         text: "本应用按「现状」提供，仅在本机运行，不提供账号、云端同步、跨设备传输或在线服务。")
                LegalRow(title: "自行备份",
                         text: "本机数据不会自动同步到其他设备。卸载应用、抹除数据或更换设备前，请先导出 JSON 备份；数据丢失后我们无法代为恢复。")
                LegalRow(title: "示例内容",
                         text: "首次启动自带的示例内容仅用于展示。添加自己的内容前，应用会提供一次清空示例的机会。")
            }

            Section("使用边界") {
                LegalRow(title: "记录内容",
                         text: "10K 跑步成绩为手动录入，配速、目标进度与节奏方案由本机计算，仅供参考，不构成医疗、训练或竞赛建议。")
                LegalRow(title: "知识产权",
                         text: "应用内的界面设计、角色形象、表情与文案仅用于本应用展示。未经许可，不得复制、分发或用于其他商业用途。")
                LegalRow(title: "合规使用",
                         text: "请勿将本应用用于任何违法用途。因个人使用方式产生的后果由使用者自行承担。")
            }

            Section("其他") {
                LegalRow(title: "条款更新",
                         text: "条款如有更新，将在本页面公布并随应用版本生效。")
                LegalRow(title: "适用法律",
                         text: "本条款适用中华人民共和国法律。如有疑问，可通过 App Store 商品页的开发者支持渠道联系。")
            }
        }
        .navigationTitle("使用条款")
        .navigationBarTitleDisplayMode(.inline)
    }
}

struct AboutView: View {
    var body: some View {
        List {
            Section {
                VStack(alignment: .leading, spacing: 10) {
                    HStack(spacing: 12) {
                        ExpressionView(expression: .grin, size: 44)
                        VStack(alignment: .leading, spacing: 3) {
                            Text("小橙搭子")
                                .font(AppFont.round(20))
                                .foregroundStyle(Palette.text)
                            Text("一起过日子，一起决定，一起跑步。")
                                .font(.system(size: 12))
                                .foregroundStyle(Palette.secondary)
                        }
                        Spacer()
                    }
                    Text("一份可以按需重做的私人 App 样例：不联网、不登录，日子、安排、决定与 10 公里，全部留在你自己的手机里。")
                        .font(.system(size: 13))
                        .lineSpacing(4)
                        .foregroundStyle(Palette.secondary)
                }
                .padding(.vertical, 6)
            }

            Section("应用信息") {
                HStack {
                    Text("版本")
                    Spacer()
                    Text("v1.0 · 离线版").foregroundStyle(Palette.secondary)
                }
                HStack {
                    Text("运行方式")
                    Spacer()
                    Text("纯本机 · 零网络请求").foregroundStyle(Palette.secondary)
                }
                HStack {
                    Text("数据位置")
                    Spacer()
                    Text("本机 SwiftData").foregroundStyle(Palette.secondary)
                }
            }

            Section("支持与说明") {
                LegalRow(title: "使用支持",
                         text: "如需帮助或咨询私人定制，可通过 App Store 商品页的开发者支持渠道联系。")
                LegalRow(title: "资源说明",
                         text: "应用内嵌的字体、表情与插画均为本地离线资源，不向外部传输。")
            }

            Section("法律信息") {
                NavigationLink { PrivacyPolicyView() } label: { Label("隐私政策", systemImage: "hand.raised") }
                NavigationLink { TermsView() } label: { Label("使用条款", systemImage: "doc.text") }
            }
        }
        .navigationTitle("关于与支持")
        .navigationBarTitleDisplayMode(.inline)
    }
}

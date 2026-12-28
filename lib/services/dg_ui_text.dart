import 'package:flutter/material.dart';
import '../l10n/app_localizations.dart';
import 'dg_ui_catalogue.dart';
import 'translation_runtime.dart';

/// App-wide UI copy translator. It reads the active Flutter locale on every
/// build, so changing the locale updates visible text without restarting.
class DgUiText {
  DgUiText._();

  static const Map<String, Map<String, String>>
  _extra = <String, Map<String, String>>{
    "zh": <String, String>{
      "Preparing DēGlitch…": "正在准备 DēGlitch…",
      "DēGlitch could not finish starting": "DēGlitch 无法完成启动",
      "Check the app setup and try again.": "请检查应用设置后重试。",
      "Retry": "重试",
      "Return to account check": "返回账户检查",
      "This destination is not registered yet": "此页面尚未注册",
      "Sign out and restart": "退出并重新启动",
      "Sign in required after signing out.": "退出后需要重新登录。",
      "Change Password": "更改密码",
      "Protect your account": "保护您的账户",
      "Confirm your current password before choosing a new one. Passwords are case-sensitive.":
          "选择新密码前，请先确认当前密码。密码区分大小写。",
      "Update password": "更新密码",
      "Password strength": "密码强度",
      "Password changes are not available for this sign-in method.":
          "此登录方式不支持更改密码。",
      "Your password has been updated successfully.": "密码已成功更新。",
      "Clear connection history?": "清除连接历史记录？",
      "Clear history": "清除历史记录",
      "Connection History": "连接历史",
      "Recent sessions": "最近的会话",
      "Your connections at a glance": "一览您的连接情况",
      "Reset filters": "重置筛选条件",
      "SESSION DETAILS": "会话详情",
      "Close": "关闭",
      "Diagnostics": "诊断",
      "Quick Access": "快捷入口",
      "More": "更多",
      "Your connectivity toolkit": "您的连接工具箱",
      "Manage tools, connection behavior and support.": "管理工具、连接行为和支持。",
      "DēGlitch": "DēGlitch",
      "Detect. Adapt. Connect. · Release details in About DēGlitch.":
          "检测 · 适应 · 连接。请在“关于 DēGlitch”查看版本信息。",
      "Soon": "即将推出",
      "Create notification": "创建通知",
      "Publish an app announcement or send a personal account update.":
          "发布应用公告或发送个人账户更新。",
      "All users": "所有用户",
      "One user": "单个用户",
      "General": "常规",
      "Maintenance": "维护",
      "Security": "安全",
      "Account": "账户",
      "Product update": "产品更新",
      "Publish": "发布",
      "Notifications": "通知",
      "You": "您",
      "You're all caught up": "您已查看所有通知",
      "There are no notifications right now. Announcements and updates for your account will appear here.":
          "目前没有通知。应用公告和账户更新会显示在这里。",
      "Some notification sources could not be refreshed. Your inbox is still available.":
          "部分通知来源无法刷新，但您仍可查看收件箱。",
      "Smarter Connectivity. Safer Tomorrow.": "更智能的连接，更安全的明天。",
      "Our purpose": "我们的使命",
      "Latest release notes": "最新版本说明",
      "Release information could not be refreshed. Showing the app information available on this device.":
          "无法刷新版本信息。正在显示此设备上可用的应用信息。",
      "Core areas": "核心功能",
      "Adaptive connectivity": "自适应连接",
      "Recommendations based on available context and measurements.":
          "根据可用环境信息和测量数据提供建议。",
      "Network health and diagnostics": "网络状态与诊断",
      "Connection indicators and guided troubleshooting.": "连接状态指标和引导式故障排查。",
      "Activity and network profiles": "活动和网络配置",
      "Preference presets for different activities and environments.":
          "针对不同活动和环境的偏好预设。",
      "Security and privacy controls": "安全与隐私控制",
      "User-facing controls designed around data minimization.":
          "以数据最小化为原则设计的用户控制选项。",
      "Intended platform scope": "目标平台范围",
      "Platform availability depends on implementation and verification for each operating system.":
          "平台可用性取决于各操作系统上的实现和验证情况。",
      "Information and policies": "信息与政策",
      "Privacy policy": "隐私政策",
      "Terms of use": "使用条款",
      "Open-source licenses": "开源许可证",
      "DēGlitch project": "DēGlitch 项目",
      "Built as a software engineering project": "作为软件工程项目构建",
      "© DēGlitch": "© DēGlitch",
      "Your account": "您的账户",
      "Select your country": "选择您的国家/地区",
      "Your account information is stored securely in your DēGlitch profile.":
          "您的账户信息安全地存储在 DēGlitch 个人资料中。",
      "Choose your activity": "选择您的活动",
      "Each profile expresses different connection priorities. DēGlitch can use these preferences when its recommendation service is connected.":
          "每个配置代表不同的连接优先级。连接推荐服务后，DēGlitch 可以使用这些偏好。",
      "Measurement details": "测量详情",
      "Your preferences are saved to your account and guide advisory recommendations. They do not automatically switch VPN servers or start background monitoring.":
          "您的偏好会保存到账户并用于提供建议，但不会自动切换 VPN 服务器或启动后台监控。",
      "How can we help?": "我们能如何帮助您？",
      "Find answers or get help with your connection.": "查找答案或获取连接方面的帮助。",
      "Tap to open": "点击打开",
      "Language Settings": "语言设置",
      "Choose Your Language": "选择您的语言",
      "Select your preferred language. You can change this anytime.":
          "选择您偏好的语言。您可以随时更改。",
      "Save": "保存",
      "Delete profile?": "删除配置？",
      "Connection profiles": "连接配置",
      "Save preference presets for different places and activities.":
          "为不同地点和活动保存偏好预设。",
      "Starter suggestions · saved to your DēGlitch account when available":
          "初始建议 · 可用时保存到您的 DēGlitch 账户",
      "Tap to select": "点击选择",
      "Set default": "设为默认",
      "Your privacy, your control": "您的隐私，由您掌控",
      "Choose what DēGlitch should retain and review security controls available on your platform.":
          "选择 DēGlitch 应保留的信息，并查看平台上可用的安全控制。",
      "Availability depends on operating-system APIs and the selected connectivity implementation. These controls do not enforce protection until connected to platform services.":
          "可用性取决于操作系统 API 和所选连接实现。连接到平台服务之前，这些选项不会实际执行保护。",
      "Featured profile": "精选配置",
      "Other Available Profiles": "其他可用配置",
      "All Available Profiles": "所有可用配置",
      "Recently used profiles": "最近使用的配置",
      "No recent profiles yet": "暂无最近使用的配置",
      "Connect to a profile and DēGlitch will add it here automatically.":
          "连接一个配置后，DēGlitch 会自动将其添加到这里。",
      "Send message": "发送消息",
      "AI Assistance": "AI 助手",
      "Ask DēGlitch Assistant…": "询问 DēGlitch 助手…",
      "Why is my connection slow?": "为什么我的连接速度很慢？",
      "Recommend a server": "推荐一台服务器",
      "Explain my diagnostics": "解释我的诊断结果",
      "How can I save data?": "如何节省流量？",
      "DēGlitch is a context-aware adaptive connectivity project designed to help users understand connection quality and choose appropriate connectivity settings based on available network conditions, device constraints and activity preferences.":
          "DēGlitch 是一个具备情境感知能力的自适应连接项目，帮助用户了解连接质量，并根据可用网络状况、设备限制和活动偏好选择合适的连接设置。",
      "Delete": "删除",
      "Current password": "当前密码",
      "Enter your current password.": "请输入当前密码。",
      "New password": "新密码",
      "Confirm new password": "确认新密码",
      "Use at least 12 characters.": "至少使用 12 个字符。",
      "Include at least one uppercase letter.": "至少包含一个大写字母。",
      "Include at least one lowercase letter.": "至少包含一个小写字母。",
      "Include at least one special character.": "至少包含一个特殊字符。",
      "Choose a password different from your current one.": "请使用不同于当前密码的新密码。",
      "Start typing to check password strength": "开始输入以检查密码强度",
      "Weak password": "弱密码",
      "Getting stronger": "强度正在提高",
      "Strong password": "强密码",
      "12+ characters": "12 个以上字符",
      "Special character": "特殊字符",
      "Different from current": "不同于当前密码",
      "Passwords match": "密码匹配",
      "Unknown location": "未知位置",
      "This connection is currently active.": "此连接当前处于活动状态。",
      "The session ended unexpectedly or its final status was not recorded.":
          "会话意外结束，或未记录最终状态。",
      "Connection history cleared.": "连接历史已清除。",
      "Avg. measured health": "平均测量健康度",
      "Total time": "总时长",
      "All time": "全部时间",
      "7 days": "7 天",
      "30 days": "30 天",
      "No matching sessions": "没有匹配的会话",
      "No connection history yet": "暂无连接历史",
      "Try another status or date range to see more sessions.":
          "尝试其他状态或日期范围以查看更多会话。",
      "Your saved connection sessions will appear here after you connect.":
          "连接后，保存的连接会话将显示在这里。",
      "Connection health": "连接健康状况",
      "Not measured": "未测量",
      "Data received": "接收数据",
      "Data sent": "发送数据",
      "Internet Connection": "互联网连接",
      "Packet Loss Test": "丢包测试",
      "TCP Connection Time": "TCP 连接时间",
      "Jitter Test": "抖动测试",
      "Server Load": "服务器负载",
      "VPN Endpoint": "VPN 端点",
      "Running Tests...": "正在运行测试…",
      "Tests Cancelled": "测试已取消",
      "Diagnostics Complete": "诊断完成",
      "This may take a few seconds": "这可能需要几秒钟",
      "You can run the diagnostics again": "您可以再次运行诊断",
      "Run Again": "再次运行",
      "Checking…": "正在检查…",
      "Checking tunnel status...": "正在检查隧道状态…",
      "Connected — internet verified": "已连接 — 已验证互联网",
      "Tunnel active — checking server response": "隧道已启用 — 正在检查服务器响应",
      "Auto-connect could not start. You can connect manually.":
          "自动连接无法启动。您可以手动连接。",
      "Last handshake": "上次握手",
      "Tunnel active": "隧道已启用",
      "Server Recommendation": "服务器推荐",
      "AI selects the best server for you": "AI 为您选择最佳服务器",
      "Run Diagnostics": "运行诊断",
      "Check your connection health": "检查您的连接状态",
      "View Connection History": "查看连接历史",
      "See past connections": "查看过去的连接",
      "QUICK TOOLS": "快捷工具",
      "CONNECTION PREFERENCES": "连接偏好",
      "MORE OPTIONS": "更多选项",
      "Check connection": "检查连接",
      "Find a better route": "寻找更佳线路",
      "Past sessions": "过去的会话",
      "Auto-connect": "自动连接",
      "Connect the last selected profile when DēGlitch opens":
          "DēGlitch 启动时连接上次选择的配置",
      "Lite Mode": "轻量模式",
      "Reduce optional foreground polling and diagnostics checks":
          "减少非必要的前台轮询和诊断检查",
      "Data Saver": "流量节省",
      "Reduce how often optional connection probes run": "降低可选连接探测的频率",
      "Not available until per-app routing is implemented": "在实现按应用路由之前不可用",
      "Troubleshooting and FAQs": "故障排除与常见问题",
      "Version, app information and credits": "版本、应用信息和致谢",
      "Back": "返回",
      "New conversation": "新对话",
      "Test API connection": "测试 API 连接",
      "Audience": "接收对象",
      "Recipient Firebase UID": "接收者 Firebase UID",
      "Paste the recipient user UID": "粘贴接收者用户 UID",
      "Category": "类别",
      "Title": "标题",
      "Message": "消息",
      "Enable push notifications": "启用推送通知",
      "About DēGlitch": "关于 DēGlitch",
      "Account Information": "账户信息",
      "Change password": "更改密码",
      "Update your sign-in credentials": "更新您的登录凭据",
      "Activity Preferences": "活动偏好",
      "Prefer low latency": "优先考虑低延迟",
      "Give response time higher weight": "提高响应时间的权重",
      "Prefer stability": "优先考虑稳定性",
      "Give consistency and low loss higher weight": "提高连接一致性和低丢包的权重",
      "Adaptive recommendations": "自适应建议",
      "Allow suggestions to reflect this profile": "允许建议参考此配置",
      "Background checks": "后台检查",
      "Permit non-essential periodic checks": "允许非必要的定期检查",
      "Run diagnostics": "运行诊断",
      "Contact support": "联系支持团队",
      "Search help articles": "搜索帮助文章",
      "No matching articles": "没有匹配的文章",
      "Try another phrase or choose a different category.": "尝试其他关键词或选择不同类别。",
      "Add profile": "添加配置",
      "Edit profile": "编辑配置",
      "Delete profile": "删除配置",
      "Network Profiles": "网络配置",
      "Security & Privacy": "安全与隐私",
      "Kill switch": "网络锁定开关",
      "Block traffic if the tunnel drops, where supported":
          "在支持的情况下，隧道断开时阻止网络流量",
      "Secure DNS preference": "安全 DNS 偏好",
      "Prefer configured DNS protection when supported":
          "在支持的情况下优先使用已配置的 DNS 保护",
      "Minimize diagnostic data": "尽量减少诊断数据",
      "Clear history after 30 days": "30 天后清除历史记录",
      "Preference only until storage cleanup is integrated":
          "在集成存储清理功能之前，此项仅为偏好设置",
      "App permissions": "应用权限",
      "Review permissions requested by your device": "查看设备请求的权限",
      "Privacy details": "隐私详情",
      "What is collected and why": "收集哪些数据以及原因",
      "Export my data": "导出我的数据",
      "Prepare a copy of available locally stored data": "准备一份本地可用存储数据的副本",
      "Save changes": "保存更改",
      "Email address": "电子邮箱地址",
      "Country": "国家/地区",
      "Subject": "主题",
      "Enter a subject.": "请输入主题。",
      "Please provide at least 10 characters.": "请至少输入 10 个字符。",
      "Submit report": "提交报告",
      "Send request": "发送请求",
      "Help & Support": "帮助与支持",
      "Profile": "个人资料",
      "Home": "首页",
      "Servers": "服务器",
      "Recommend": "推荐",
      "History": "历史记录",
      "Sessions": "会话",
      "Duration": "时长",
      "Activity": "活动",
      "Health": "健康状况",
      "Started": "开始时间",
      "Activity profile": "活动配置",
      "Profile name": "配置名称",
      "Short description": "简短描述",
      "Network preference": "网络偏好",
      "Create profile": "创建配置",
      "Use selected profile": "使用所选配置",
      "Report a problem": "报告问题",
      "Save preferences": "保存偏好",
      "Select your country / region": "选择国家/地区",
      "No profiles yet": "暂无配置",
      "Unable to check your session": "无法检查您的会话",
      "Please check your connection and try again.": "请检查网络连接后重试。",
      "Checking your account role…": "正在检查您的账户角色…",
      "We could not load your account role. Check your connection and try again.":
          "无法加载您的账户角色。请检查网络连接后重试。",
      "Account setup needs attention": "账户设置需要处理",
      "Role route not configured": "角色路由尚未配置",
      "Opening your DēGlitch workspace…": "正在打开您的 DēGlitch 工作区…",
      "Sign out": "退出登录",
      "Gaming": "游戏",
      "Streaming": "流媒体",
      "Studying": "学习",
      "Working": "工作",
      "Browsing": "浏览",
      "Video Call": "视频通话",
      "Wi-Fi": "Wi-Fi",
      "Mobile data": "移动数据",
      "Any available": "任意可用网络",
      "The passwords do not match.": "两次输入的密码不一致。",
      "Choose a stronger password.": "请选择更强的密码。",
      "Please sign in again, then retry changing your password.":
          "请重新登录，然后再次尝试更改密码。",
      "Check your internet connection and try again.": "请检查互联网连接后重试。",
      "Could not update your password.": "无法更新密码。",
      "Enter a recipient UID.": "请输入接收者 UID。",
      "Enter a title.": "请输入标题。",
      "Enter a message.": "请输入消息。",
      "Enter your first name.": "请输入名字。",
      "Enter your last name.": "请输入姓氏。",
      "Please select your country.": "请选择国家/地区。",
      "Please select your country / region.": "请选择国家/地区。",
      "Not recorded": "未记录",
      "Address received successfully.": "地址已成功接收。",
      "DēGlitch profile": "DēGlitch 配置",
      "DēGlitch user": "DēGlitch 用户",
      "Just now": "刚刚",
      "Account status": "账户状态",
      "Account type": "账户类型",
      "Email verified": "邮箱已验证",
      "Personal details": "个人信息",
      "No email available": "没有可用的邮箱",
      "Loading your account information…": "正在加载账户信息…",
      "Your account profile is not available.": "账户资料不可用。",
      "Your account information has been saved.": "账户信息已保存。",
      "Phone number (optional)": "电话号码（可选）",
      "First name": "名字",
      "Last name": "姓氏",
      "Account & connectivity": "账户与连接",
      "Account & data": "账户与数据",
      "Billing & plan": "账单与套餐",
      "Bug report": "错误报告",
      "Getting started": "入门指南",
      "Frequently asked questions": "常见问题",
      "Quick support": "快速支持",
      "Help article": "帮助文章",
      "Support request": "支持请求",
      "Your request has been submitted to DēGlitch support.":
          "您的请求已提交给 DēGlitch 支持团队。",
      "We could not submit your request. Check the support_tickets Firestore owner rule and try again.":
          "无法提交请求。请检查 support_tickets Firestore 所有者规则后重试。",
      "Your saved profiles are not syncing right now. The screen remains available on this device.":
          "保存的配置目前无法同步，但此页面仍可在此设备上使用。",
      "Starter profiles are saved locally. Enable the Firestore network_profiles owner rule to sync them.":
          "初始配置已保存在本地。启用 Firestore network_profiles 所有者规则即可同步。",
      "Profile saved on this device. Account sync requires the Firestore network_profiles owner rule.":
          "配置已保存在此设备。账户同步需要 Firestore network_profiles 所有者规则。",
      "Profile removal is local only until Firestore permissions are updated.":
          "在更新 Firestore 权限之前，删除配置仅在本地生效。",
      "Default profile saved locally; Firestore sync needs updated owner rules.":
          "默认配置已保存在本地；Firestore 同步需要更新所有者规则。",
      "Profile selected. Account sync is unavailable until Firestore permissions are updated.":
          "已选择配置。更新 Firestore 权限之前，账户同步不可用。",
      "Showing DēGlitch help articles while new published articles are unavailable.":
          "新发布的文章暂不可用，正在显示 DēGlitch 帮助文章。",
      "Showing the built-in help articles. Published support content could not be refreshed.":
          "正在显示内置帮助文章。无法刷新已发布的支持内容。",
      "Showing the last saved device preferences. Firestore sync is currently unavailable.":
          "正在显示设备上最后保存的偏好。Firestore 同步目前不可用。",
      "Showing your saved device preferences. Account sync is temporarily unavailable.":
          "正在显示您保存在设备上的偏好。账户同步暂时不可用。",
      "Activity preferences saved successfully.": "活动偏好已成功保存。",
      "Activity preference saved on this device. Account sync is unavailable until Firestore access is fixed.":
          "活动偏好已保存在此设备。修复 Firestore 访问权限后才能同步账户。",
      "Saved locally, but the connection test could not finish: ":
          "已在本地保存，但连接测试未能完成：",
      "Could not evaluate these priorities: ": "无法评估这些优先级：",
      "Connection history is saved on this device. Account sync is temporarily unavailable.":
          "连接历史保存在此设备上。账户同步暂时不可用。",
      "Showing your saved sessions on this device. Account sync is temporarily unavailable.":
          "正在显示此设备上保存的会话。账户同步暂时不可用。",
      "Showing sessions saved on this device. They are not yet available to your other devices.":
          "正在显示此设备上保存的会话。其他设备暂时无法访问这些会话。",
      "Some recent sessions are still saved only on this device.":
          "部分最近的会话仍仅保存在此设备上。",
      "Showing the last saved sessions on this device while account sync reconnects.":
          "账户同步恢复期间，正在显示此设备上最后保存的会话。",
      "Push notifications are enabled on this device.": "此设备已启用推送通知。",
      "Push notifications could not be enabled: ": "无法启用推送通知：",
      "Interrupted": "已中断",
      "Active": "活动中",
      "Success": "成功",
      "PERSONAL": "个人",
      "Create a profile to save your preferred activity and network settings.":
          "创建配置以保存您偏好的活动和网络设置。",
      "Save profile": "保存配置",
      "Edit network profile": "编辑网络配置",
      "Create network profile": "创建网络配置",
      "Choose another default profile before deleting this one.":
          "删除此配置前，请先选择其他默认配置。",
      "Secure tunnel": "安全隧道",
      "Tunnel Active": "隧道已启用",
      "Sierra Leone": "塞拉利昂",
      "United States": "美国",
      "United Kingdom": "英国",
      "South Africa": "南非",
      "South Korea": "韩国",
      "United Arab Emirates": "阿联酋",
      "Performance": "性能",
      "Reliability": "可靠性",
      "Data efficient": "节省流量",
      "Stability": "稳定性",
      "Low latency": "低延迟",
      "Low jitter": "低抖动",
      "High performance": "高性能",
      "Bandwidth": "带宽",
      "Reliable connection": "可靠连接",
      "Hide password": "隐藏密码",
      "Show password": "显示密码",
      "State / Province / Region (Optional)": "州/省/地区（可选）",
      "Unable to create authentication account.": "无法创建身份验证账户。",
      "Your current password is incorrect.": "当前密码不正确。",
      "Both the TCP and HTTPS reachability probes failed.":
          "TCP 和 HTTPS 可达性检测均失败。",
      "Gateway packet loss is not measured by the current Android probe service.":
          "当前 Android 探测服务尚未测量网关丢包率。",
      "Internet reachability verified by TCP/HTTPS probes.":
          "已通过 TCP/HTTPS 探测验证互联网可达性。",
      "Jitter requires repeated gateway RTT samples; that measurement is not available yet.":
          "抖动测量需要多次网关 RTT 样本；目前尚无此测量数据。",
      "No active DēGlitch profile is recorded.": "未记录活动中的 DēGlitch 配置。",
      "No fresh, trusted server-load measurement is currently exposed to this app.":
          "此应用目前无法获取最新且可信的服务器负载测量值。",
      "TCP connection to 1.1.1.1:443 could not be timed.":
          "无法测量到 1.1.1.1:443 的 TCP 连接时间。",
      "The Android VPN status service did not return a result.":
          "Android VPN 状态服务未返回结果。",
      "Preference saved on this device. Account sync is not available yet.":
          "偏好已保存在此设备。账户同步暂不可用。",
      "Preference saved to your account.": "偏好已保存到账户。",
      "Showing your saved device preferences. Cloud sync is temporarily unavailable.":
          "正在显示设备上保存的偏好。云同步暂时不可用。",
      "Split Tunneling is not available until Android per-app routing is implemented.":
          "在 Android 按应用路由功能实现之前，分应用隧道不可用。",
      "Enter the recipient UID.": "请输入接收者 UID。",
      "Sign-in and security": "登录与安全",
      "Balance throughput and stable playback.": "平衡吞吐量和播放稳定性。",
      "Balanced · Data efficient": "均衡 · 节省流量",
      "Bandwidth · Stability": "带宽 · 稳定性",
      "Connection priorities": "连接优先级",
      "Favor predictable connectivity while moving.": "移动时优先选择稳定可预测的连接。",
      "Favor reliable access to development tools.": "优先确保开发工具的可靠访问。",
      "Low latency · Low jitter": "低延迟 · 低抖动",
      "Prefer consistent quality for meetings and calls.": "优先保证会议和通话质量稳定。",
      "Prioritize responsive connections for online play.": "优先选择响应迅速的在线游戏连接。",
      "Showing your saved device preferences. Account sync will resume when Firestore owner access is available.":
          "正在显示设备上保存的偏好。Firestore 所有者访问权限恢复后将继续同步账户。",
      "Stability · Low packet loss": "稳定性 · 低丢包",
      "Stable · Low latency": "稳定 · 低延迟",
      "Support learning platforms and research sessions.": "支持学习平台和研究活动。",
      "Test connection priorities": "测试连接优先级",
      "Testing current priorities…": "正在测试当前优先级…",
      "Use a balanced profile for everyday browsing.": "日常浏览使用均衡配置。",
      "Use priorities from a custom network profile.": "使用自定义网络配置中的优先级。",
      "Your saved network-profile priorities": "已保存的网络配置优先级",
      "How do I change my activity profile?": "如何更改活动配置？",
      "How do I connect?": "如何连接？",
      "How is my data handled?": "我的数据如何处理？",
      "Lite Mode is intended to reduce non-essential background work on constrained networks or devices. Its actual effect depends on which background tasks are enabled in the implementation.":
          "轻量模式旨在减少网络或设备受限时非必要的后台工作。实际效果取决于实现中启用的后台任务。",
      "Open Home, import or select a supported local profile, then use the connection control. Follow any operating-system permission prompt. The status should reflect the underlying connection service.":
          "打开首页，导入或选择受支持的本地配置，然后使用连接控件。按照操作系统的权限提示操作。状态应反映底层连接服务的实际情况。",
      "Open Profile & Settings or More, select Activity Preferences, choose an activity such as Gaming, Video Call, Streaming, Studying or Browsing, and save your preference.":
          "打开“个人资料与设置”或“更多”，选择“活动偏好”，选择游戏、视频通话、流媒体、学习或浏览等活动，然后保存偏好。",
      "Open View Connection History to see the sessions recorded by the app. Session history is only available for periods and fields that have been saved by the configured history service.":
          "打开“查看连接历史”以查看应用记录的会话。历史记录仅包含已配置历史服务保存的时间段和字段。",
      "Review Security & Privacy for available controls. The app should avoid storing secrets or unnecessary browsing content, and data retention depends on the storage features enabled.":
          "请查看“安全与隐私”中的可用控件。应用应避免存储机密或不必要的浏览内容，数据保留情况取决于已启用的存储功能。",
      "What does Lite Mode do?": "轻量模式有什么作用？",
      "Where can I review past connections?": "在哪里可以查看过去的连接？",
      "Your data": "您的数据",
      "Connection protection": "连接保护",
      "Data and diagnostics": "数据与诊断",
      "Diagnostic data preference": "诊断数据偏好",
      "History retention preference": "历史记录保留偏好",
      "Avoid collecting browsing content or unnecessary personal data":
          "避免收集浏览内容或不必要的个人数据",
      "Saved locally; account sync could not be completed.":
          "已在本地保存，但无法完成账户同步。",
      "Saved on this device. Account sync needs the Firestore security & privacy owner rule.":
          "已保存在此设备。账户同步需要 Firestore 安全与隐私所有者规则。",
      "Network profile created.": "网络配置已创建。",
      "Network profile updated.": "网络配置已更新。",
      "Saved on this device. Account sync is not available yet.":
          "已保存在此设备。账户同步暂不可用。",
      "Saved profiles": "已保存的配置",
      "Enter a profile name.": "请输入配置名称。",
      "3G/4G/5G · Data efficient": "3G/4G/5G · 流量高效",
      "Campus Wi-Fi · Reliability": "校园 Wi-Fi · 可靠性",
      "Low latency · High performance": "低延迟 · 高性能",
      "Mobile Data": "移动数据",
      "Wi-Fi · Performance": "Wi-Fi · 性能",
      "Your connectivity companion": "您的连接助手",
      "Forecast API connection": "预测 API 连接",
      "Ask about connection quality, servers or settings": "询问连接质量、服务器或设置",
      "DEVICE DATA": "设备数据",
      "Preview": "预览",
      "SUGGESTED QUESTIONS": "推荐问题",
      "You can also type your own question below.": "您也可以在下方输入自己的问题。",
      "View servers": "查看服务器",
      "Open diagnostics": "打开诊断",
      "Run Diagnostics and review the measurements available on your device. Try another eligible endpoint only when its profile is configured, and compare results under similar network conditions.":
          "运行诊断并查看设备上可用的测量结果。只有在配置了相应配置文件时，才尝试其他符合条件的端点，并在相似网络条件下比较结果。",
    },
    "es": <String, String>{
      "Preparing DēGlitch…": "Preparando DēGlitch…",
      "DēGlitch could not finish starting": "DēGlitch no pudo iniciarse",
      "Check the app setup and try again.":
          "Comprueba la configuración de la aplicación e inténtalo de nuevo.",
      "Retry": "Reintentar",
      "Return to account check": "Volver a la comprobación de la cuenta",
      "This destination is not registered yet":
          "Este destino aún no está registrado",
      "Sign out and restart": "Cerrar sesión y reiniciar",
      "Sign in required after signing out.":
          "Debes iniciar sesión después de cerrar sesión.",
      "Change Password": "Cambiar contraseña",
      "Protect your account": "Protege tu cuenta",
      "Confirm your current password before choosing a new one. Passwords are case-sensitive.":
          "Confirma tu contraseña actual antes de elegir una nueva. Las contraseñas distinguen entre mayúsculas y minúsculas.",
      "Update password": "Actualizar contraseña",
      "Password strength": "Seguridad de la contraseña",
      "Password changes are not available for this sign-in method.":
          "Este método de inicio de sesión no permite cambiar la contraseña.",
      "Your password has been updated successfully.":
          "Tu contraseña se ha actualizado correctamente.",
      "Clear connection history?": "¿Borrar el historial de conexiones?",
      "Clear history": "Borrar historial",
      "Connection History": "Historial de conexiones",
      "Recent sessions": "Sesiones recientes",
      "Your connections at a glance": "Un resumen de tus conexiones",
      "Reset filters": "Restablecer filtros",
      "SESSION DETAILS": "DETALLES DE LA SESIÓN",
      "Close": "Cerrar",
      "Diagnostics": "Diagnóstico",
      "Quick Access": "Acceso rápido",
      "More": "Más",
      "Your connectivity toolkit": "Tus herramientas de conectividad",
      "Manage tools, connection behavior and support.":
          "Gestiona herramientas, el comportamiento de la conexión y la asistencia.",
      "DēGlitch": "DēGlitch",
      "Detect. Adapt. Connect. · Release details in About DēGlitch.":
          "Detecta. Adáptate. Conéctate. · Consulta la versión en Acerca de DēGlitch.",
      "Soon": "Próximamente",
      "Create notification": "Crear notificación",
      "Publish an app announcement or send a personal account update.":
          "Publica un anuncio de la aplicación o envía una actualización personal.",
      "All users": "Todos los usuarios",
      "One user": "Un usuario",
      "General": "General",
      "Maintenance": "Mantenimiento",
      "Security": "Seguridad",
      "Account": "Cuenta",
      "Product update": "Actualización del producto",
      "Publish": "Publicar",
      "Notifications": "Notificaciones",
      "You": "Tú",
      "You're all caught up": "Estás al día",
      "There are no notifications right now. Announcements and updates for your account will appear here.":
          "No hay notificaciones por ahora. Aquí aparecerán los anuncios y las actualizaciones de tu cuenta.",
      "Some notification sources could not be refreshed. Your inbox is still available.":
          "No se pudieron actualizar algunas fuentes de notificaciones. Tu bandeja sigue disponible.",
      "Smarter Connectivity. Safer Tomorrow.":
          "Conectividad más inteligente. Un mañana más seguro.",
      "Our purpose": "Nuestro propósito",
      "Latest release notes": "Notas de la última versión",
      "Release information could not be refreshed. Showing the app information available on this device.":
          "No se pudo actualizar la información de la versión. Se muestra la información disponible en este dispositivo.",
      "Core areas": "Áreas principales",
      "Adaptive connectivity": "Conectividad adaptativa",
      "Recommendations based on available context and measurements.":
          "Recomendaciones basadas en el contexto y las mediciones disponibles.",
      "Network health and diagnostics": "Estado y diagnóstico de la red",
      "Connection indicators and guided troubleshooting.":
          "Indicadores de conexión y solución guiada de problemas.",
      "Activity and network profiles": "Perfiles de actividad y red",
      "Preference presets for different activities and environments.":
          "Preferencias predefinidas para distintas actividades y entornos.",
      "Security and privacy controls": "Controles de seguridad y privacidad",
      "User-facing controls designed around data minimization.":
          "Controles diseñados para minimizar los datos.",
      "Intended platform scope": "Alcance previsto de las plataformas",
      "Platform availability depends on implementation and verification for each operating system.":
          "La disponibilidad depende de la implementación y verificación en cada sistema operativo.",
      "Information and policies": "Información y políticas",
      "Privacy policy": "Política de privacidad",
      "Terms of use": "Términos de uso",
      "Open-source licenses": "Licencias de código abierto",
      "DēGlitch project": "Proyecto DēGlitch",
      "Built as a software engineering project":
          "Desarrollado como proyecto de ingeniería de software",
      "© DēGlitch": "© DēGlitch",
      "Your account": "Tu cuenta",
      "Select your country": "Selecciona tu país",
      "Your account information is stored securely in your DēGlitch profile.":
          "La información de tu cuenta se almacena de forma segura en tu perfil de DēGlitch.",
      "Choose your activity": "Elige tu actividad",
      "Each profile expresses different connection priorities. DēGlitch can use these preferences when its recommendation service is connected.":
          "Cada perfil define distintas prioridades de conexión. DēGlitch puede usar estas preferencias cuando el servicio de recomendaciones esté conectado.",
      "Measurement details": "Detalles de medición",
      "Your preferences are saved to your account and guide advisory recommendations. They do not automatically switch VPN servers or start background monitoring.":
          "Tus preferencias se guardan en tu cuenta y orientan las recomendaciones. No cambian automáticamente los servidores VPN ni inician la supervisión en segundo plano.",
      "How can we help?": "¿Cómo podemos ayudarte?",
      "Find answers or get help with your connection.":
          "Encuentra respuestas u obtén ayuda con tu conexión.",
      "Tap to open": "Toca para abrir",
      "Language Settings": "Configuración de idioma",
      "Choose Your Language": "Elige tu idioma",
      "Select your preferred language. You can change this anytime.":
          "Selecciona tu idioma preferido. Puedes cambiarlo cuando quieras.",
      "Save": "Guardar",
      "Delete profile?": "¿Eliminar perfil?",
      "Connection profiles": "Perfiles de conexión",
      "Save preference presets for different places and activities.":
          "Guarda preferencias para distintos lugares y actividades.",
      "Starter suggestions · saved to your DēGlitch account when available":
          "Sugerencias iniciales · se guardan en tu cuenta de DēGlitch cuando esté disponible",
      "Tap to select": "Toca para seleccionar",
      "Set default": "Establecer como predeterminado",
      "Your privacy, your control": "Tu privacidad, tu control",
      "Choose what DēGlitch should retain and review security controls available on your platform.":
          "Elige qué debe conservar DēGlitch y revisa los controles de seguridad disponibles en tu plataforma.",
      "Availability depends on operating-system APIs and the selected connectivity implementation. These controls do not enforce protection until connected to platform services.":
          "La disponibilidad depende de las API del sistema operativo y de la implementación de conectividad. Estos controles no aplican protección hasta conectarse a los servicios de la plataforma.",
      "Featured profile": "Perfil destacado",
      "Other Available Profiles": "Otros perfiles disponibles",
      "All Available Profiles": "Todos los perfiles disponibles",
      "Recently used profiles": "Perfiles usados recientemente",
      "No recent profiles yet": "Aún no hay perfiles recientes",
      "Connect to a profile and DēGlitch will add it here automatically.":
          "Conéctate a un perfil y DēGlitch lo añadirá aquí automáticamente.",
      "Send message": "Enviar mensaje",
      "AI Assistance": "Asistencia de IA",
      "Ask DēGlitch Assistant…": "Pregunta al asistente de DēGlitch…",
      "Why is my connection slow?": "¿Por qué mi conexión es lenta?",
      "Recommend a server": "Recomendar un servidor",
      "Explain my diagnostics": "Explica mis diagnósticos",
      "How can I save data?": "¿Cómo puedo ahorrar datos?",
      "DēGlitch is a context-aware adaptive connectivity project designed to help users understand connection quality and choose appropriate connectivity settings based on available network conditions, device constraints and activity preferences.":
          "DēGlitch es un proyecto de conectividad adaptativa y contextual que ayuda a comprender la calidad de la conexión y elegir ajustes adecuados según la red, el dispositivo y la actividad.",
      "Delete": "Eliminar",
      "Current password": "Contraseña actual",
      "Enter your current password.": "Introduce tu contraseña actual.",
      "New password": "Nueva contraseña",
      "Confirm new password": "Confirmar nueva contraseña",
      "Use at least 12 characters.": "Usa al menos 12 caracteres.",
      "Include at least one uppercase letter.":
          "Incluye al menos una letra mayúscula.",
      "Include at least one lowercase letter.":
          "Incluye al menos una letra minúscula.",
      "Include at least one special character.":
          "Incluye al menos un carácter especial.",
      "Choose a password different from your current one.":
          "Elige una contraseña distinta de la actual.",
      "Start typing to check password strength":
          "Empieza a escribir para comprobar la seguridad",
      "Weak password": "Contraseña débil",
      "Getting stronger": "Cada vez más segura",
      "Strong password": "Contraseña segura",
      "12+ characters": "12+ caracteres",
      "Special character": "Carácter especial",
      "Different from current": "Distinta de la actual",
      "Passwords match": "Las contraseñas coinciden",
      "Unknown location": "Ubicación desconocida",
      "This connection is currently active.":
          "Esta conexión está activa actualmente.",
      "The session ended unexpectedly or its final status was not recorded.":
          "La sesión terminó inesperadamente o no se registró su estado final.",
      "Connection history cleared.": "Se borró el historial de conexiones.",
      "Avg. measured health": "Salud media medida",
      "Total time": "Tiempo total",
      "All time": "Todo el tiempo",
      "7 days": "7 días",
      "30 days": "30 días",
      "No matching sessions": "No hay sesiones coincidentes",
      "No connection history yet": "Aún no hay historial de conexiones",
      "Try another status or date range to see more sessions.":
          "Prueba otro estado o intervalo de fechas para ver más sesiones.",
      "Your saved connection sessions will appear here after you connect.":
          "Tus sesiones guardadas aparecerán aquí después de conectarte.",
      "Connection health": "Estado de la conexión",
      "Not measured": "No medido",
      "Data received": "Datos recibidos",
      "Data sent": "Datos enviados",
      "Internet Connection": "Conexión a Internet",
      "Packet Loss Test": "Prueba de pérdida de paquetes",
      "TCP Connection Time": "Tiempo de conexión TCP",
      "Jitter Test": "Prueba de fluctuación",
      "Server Load": "Carga del servidor",
      "VPN Endpoint": "Punto de conexión VPN",
      "Running Tests...": "Ejecutando pruebas…",
      "Tests Cancelled": "Pruebas canceladas",
      "Diagnostics Complete": "Diagnóstico completo",
      "This may take a few seconds": "Esto puede tardar unos segundos",
      "You can run the diagnostics again":
          "Puedes volver a ejecutar el diagnóstico",
      "Run Again": "Ejecutar de nuevo",
      "Checking…": "Comprobando…",
      "Checking tunnel status...": "Comprobando el estado del túnel…",
      "Connected — internet verified": "Conectado — Internet verificado",
      "Tunnel active — checking server response":
          "Túnel activo — comprobando la respuesta del servidor",
      "Auto-connect could not start. You can connect manually.":
          "No se pudo iniciar la conexión automática. Puedes conectarte manualmente.",
      "Last handshake": "Último intercambio",
      "Tunnel active": "Túnel activo",
      "Server Recommendation": "Recomendación de servidor",
      "AI selects the best server for you":
          "La IA elige el mejor servidor para ti",
      "Run Diagnostics": "Ejecutar diagnóstico",
      "Check your connection health": "Comprueba el estado de tu conexión",
      "View Connection History": "Ver historial de conexiones",
      "See past connections": "Ver conexiones anteriores",
      "QUICK TOOLS": "HERRAMIENTAS RÁPIDAS",
      "CONNECTION PREFERENCES": "PREFERENCIAS DE CONEXIÓN",
      "MORE OPTIONS": "MÁS OPCIONES",
      "Check connection": "Comprobar conexión",
      "Find a better route": "Buscar una mejor ruta",
      "Past sessions": "Sesiones anteriores",
      "Auto-connect": "Conexión automática",
      "Connect the last selected profile when DēGlitch opens":
          "Conecta el último perfil seleccionado al abrir DēGlitch",
      "Lite Mode": "Modo Lite",
      "Reduce optional foreground polling and diagnostics checks":
          "Reduce las consultas en primer plano y las comprobaciones de diagnóstico opcionales",
      "Data Saver": "Ahorro de datos",
      "Reduce how often optional connection probes run":
          "Reduce la frecuencia de las pruebas de conexión opcionales",
      "Not available until per-app routing is implemented":
          "No disponible hasta implementar el enrutamiento por aplicación",
      "Troubleshooting and FAQs":
          "Solución de problemas y preguntas frecuentes",
      "Version, app information and credits":
          "Versión, información de la aplicación y créditos",
      "Back": "Atrás",
      "New conversation": "Nueva conversación",
      "Test API connection": "Probar conexión API",
      "Audience": "Destinatarios",
      "Recipient Firebase UID": "UID de Firebase del destinatario",
      "Paste the recipient user UID": "Pega el UID del usuario destinatario",
      "Category": "Categoría",
      "Title": "Título",
      "Message": "Mensaje",
      "Enable push notifications": "Activar notificaciones push",
      "About DēGlitch": "Acerca de DēGlitch",
      "Account Information": "Información de la cuenta",
      "Change password": "Cambiar contraseña",
      "Update your sign-in credentials": "Actualiza tus credenciales de acceso",
      "Activity Preferences": "Preferencias de actividad",
      "Prefer low latency": "Priorizar baja latencia",
      "Give response time higher weight":
          "Dar más importancia al tiempo de respuesta",
      "Prefer stability": "Priorizar la estabilidad",
      "Give consistency and low loss higher weight":
          "Dar más importancia a la consistencia y a la baja pérdida",
      "Adaptive recommendations": "Recomendaciones adaptativas",
      "Allow suggestions to reflect this profile":
          "Permitir que las sugerencias reflejen este perfil",
      "Background checks": "Comprobaciones en segundo plano",
      "Permit non-essential periodic checks":
          "Permitir comprobaciones periódicas no esenciales",
      "Run diagnostics": "Ejecutar diagnóstico",
      "Contact support": "Contactar con soporte",
      "Search help articles": "Buscar artículos de ayuda",
      "No matching articles": "No hay artículos coincidentes",
      "Try another phrase or choose a different category.":
          "Prueba otra frase o elige otra categoría.",
      "Add profile": "Añadir perfil",
      "Edit profile": "Editar perfil",
      "Delete profile": "Eliminar perfil",
      "Network Profiles": "Perfiles de red",
      "Security & Privacy": "Seguridad y privacidad",
      "Kill switch": "Interruptor de bloqueo",
      "Block traffic if the tunnel drops, where supported":
          "Bloquea el tráfico si se interrumpe el túnel, cuando sea compatible",
      "Secure DNS preference": "Preferencia de DNS seguro",
      "Prefer configured DNS protection when supported":
          "Prioriza la protección DNS configurada cuando sea compatible",
      "Minimize diagnostic data": "Minimizar los datos de diagnóstico",
      "Clear history after 30 days": "Borrar el historial después de 30 días",
      "Preference only until storage cleanup is integrated":
          "Solo es una preferencia hasta integrar la limpieza del almacenamiento",
      "App permissions": "Permisos de la aplicación",
      "Review permissions requested by your device":
          "Revisa los permisos solicitados por tu dispositivo",
      "Privacy details": "Detalles de privacidad",
      "What is collected and why": "Qué se recopila y por qué",
      "Export my data": "Exportar mis datos",
      "Prepare a copy of available locally stored data":
          "Prepara una copia de los datos disponibles almacenados localmente",
      "Save changes": "Guardar cambios",
      "Email address": "Dirección de correo electrónico",
      "Country": "País",
      "Subject": "Asunto",
      "Enter a subject.": "Introduce un asunto.",
      "Please provide at least 10 characters.":
          "Escribe al menos 10 caracteres.",
      "Submit report": "Enviar informe",
      "Send request": "Enviar solicitud",
      "Help & Support": "Ayuda y soporte",
      "Profile": "Perfil",
      "Home": "Inicio",
      "Servers": "Servidores",
      "Recommend": "Recomendar",
      "History": "Historial",
      "Sessions": "Sesiones",
      "Duration": "Duración",
      "Activity": "Actividad",
      "Health": "Estado",
      "Started": "Inicio",
      "Activity profile": "Perfil de actividad",
      "Profile name": "Nombre del perfil",
      "Short description": "Descripción breve",
      "Network preference": "Preferencia de red",
      "Create profile": "Crear perfil",
      "Use selected profile": "Usar el perfil seleccionado",
      "Report a problem": "Informar de un problema",
      "Save preferences": "Guardar preferencias",
      "Select your country / region": "Selecciona tu país o región",
      "No profiles yet": "Aún no hay perfiles",
      "Unable to check your session": "No se pudo comprobar tu sesión",
      "Please check your connection and try again.":
          "Comprueba tu conexión e inténtalo de nuevo.",
      "Checking your account role…": "Comprobando el rol de tu cuenta…",
      "We could not load your account role. Check your connection and try again.":
          "No se pudo cargar el rol de tu cuenta. Comprueba tu conexión e inténtalo de nuevo.",
      "Account setup needs attention":
          "La configuración de la cuenta requiere atención",
      "Role route not configured": "La ruta del rol no está configurada",
      "Opening your DēGlitch workspace…":
          "Abriendo tu espacio de trabajo de DēGlitch…",
      "Sign out": "Cerrar sesión",
      "Gaming": "Juegos",
      "Streaming": "Streaming",
      "Studying": "Estudio",
      "Working": "Trabajo",
      "Browsing": "Navegación",
      "Video Call": "Videollamada",
      "Wi-Fi": "Wi-Fi",
      "Mobile data": "Datos móviles",
      "Any available": "Cualquiera disponible",
      "The passwords do not match.": "Las contraseñas no coinciden.",
      "Choose a stronger password.": "Elige una contraseña más segura.",
      "Please sign in again, then retry changing your password.":
          "Vuelve a iniciar sesión e intenta cambiar la contraseña de nuevo.",
      "Check your internet connection and try again.":
          "Comprueba tu conexión a Internet e inténtalo de nuevo.",
      "Could not update your password.": "No se pudo actualizar la contraseña.",
      "Enter a recipient UID.": "Introduce el UID del destinatario.",
      "Enter a title.": "Introduce un título.",
      "Enter a message.": "Introduce un mensaje.",
      "Enter your first name.": "Introduce tu nombre.",
      "Enter your last name.": "Introduce tu apellido.",
      "Please select your country.": "Selecciona tu país.",
      "Please select your country / region.": "Selecciona tu país o región.",
      "Not recorded": "No registrado",
      "Address received successfully.": "Dirección recibida correctamente.",
      "DēGlitch profile": "Perfil de DēGlitch",
      "DēGlitch user": "Usuario de DēGlitch",
      "Just now": "Ahora mismo",
      "Account status": "Estado de la cuenta",
      "Account type": "Tipo de cuenta",
      "Email verified": "Correo verificado",
      "Personal details": "Datos personales",
      "No email available": "No hay correo disponible",
      "Loading your account information…":
          "Cargando la información de tu cuenta…",
      "Your account profile is not available.":
          "El perfil de tu cuenta no está disponible.",
      "Your account information has been saved.":
          "La información de tu cuenta se ha guardado.",
      "Phone number (optional)": "Número de teléfono (opcional)",
      "First name": "Nombre",
      "Last name": "Apellido",
      "Account & connectivity": "Cuenta y conectividad",
      "Account & data": "Cuenta y datos",
      "Billing & plan": "Facturación y plan",
      "Bug report": "Informe de error",
      "Getting started": "Primeros pasos",
      "Frequently asked questions": "Preguntas frecuentes",
      "Quick support": "Ayuda rápida",
      "Help article": "Artículo de ayuda",
      "Support request": "Solicitud de soporte",
      "Your request has been submitted to DēGlitch support.":
          "Tu solicitud se ha enviado al equipo de soporte de DēGlitch.",
      "We could not submit your request. Check the support_tickets Firestore owner rule and try again.":
          "No se pudo enviar la solicitud. Comprueba la regla de propietario de support_tickets en Firestore e inténtalo de nuevo.",
      "Your saved profiles are not syncing right now. The screen remains available on this device.":
          "Tus perfiles guardados no se están sincronizando. La pantalla sigue disponible en este dispositivo.",
      "Starter profiles are saved locally. Enable the Firestore network_profiles owner rule to sync them.":
          "Los perfiles iniciales se guardan localmente. Activa la regla de propietario network_profiles de Firestore para sincronizarlos.",
      "Profile saved on this device. Account sync requires the Firestore network_profiles owner rule.":
          "Perfil guardado en este dispositivo. La sincronización requiere la regla de propietario network_profiles de Firestore.",
      "Profile removal is local only until Firestore permissions are updated.":
          "La eliminación del perfil será solo local hasta que se actualicen los permisos de Firestore.",
      "Default profile saved locally; Firestore sync needs updated owner rules.":
          "Perfil predeterminado guardado localmente; la sincronización de Firestore necesita reglas de propietario actualizadas.",
      "Profile selected. Account sync is unavailable until Firestore permissions are updated.":
          "Perfil seleccionado. La sincronización de la cuenta no está disponible hasta actualizar los permisos de Firestore.",
      "Showing DēGlitch help articles while new published articles are unavailable.":
          "Se muestran los artículos de ayuda de DēGlitch mientras no hay nuevos artículos publicados.",
      "Showing the built-in help articles. Published support content could not be refreshed.":
          "Se muestran los artículos de ayuda integrados. No se pudo actualizar el contenido publicado.",
      "Showing the last saved device preferences. Firestore sync is currently unavailable.":
          "Se muestran las últimas preferencias guardadas en el dispositivo. La sincronización de Firestore no está disponible.",
      "Showing your saved device preferences. Account sync is temporarily unavailable.":
          "Se muestran tus preferencias guardadas en el dispositivo. La sincronización de la cuenta no está disponible temporalmente.",
      "Activity preferences saved successfully.":
          "Las preferencias de actividad se han guardado correctamente.",
      "Activity preference saved on this device. Account sync is unavailable until Firestore access is fixed.":
          "Preferencia guardada en este dispositivo. La sincronización estará disponible cuando se corrija el acceso a Firestore.",
      "Saved locally, but the connection test could not finish: ":
          "Guardado localmente, pero no se pudo completar la prueba de conexión: ",
      "Could not evaluate these priorities: ":
          "No se pudieron evaluar estas prioridades: ",
      "Connection history is saved on this device. Account sync is temporarily unavailable.":
          "El historial de conexiones se guarda en este dispositivo. La sincronización de la cuenta no está disponible temporalmente.",
      "Showing your saved sessions on this device. Account sync is temporarily unavailable.":
          "Se muestran las sesiones guardadas en este dispositivo. La sincronización de la cuenta no está disponible temporalmente.",
      "Showing sessions saved on this device. They are not yet available to your other devices.":
          "Se muestran las sesiones guardadas en este dispositivo. Aún no están disponibles en tus otros dispositivos.",
      "Some recent sessions are still saved only on this device.":
          "Algunas sesiones recientes solo están guardadas en este dispositivo.",
      "Showing the last saved sessions on this device while account sync reconnects.":
          "Se muestran las últimas sesiones guardadas en este dispositivo mientras se restablece la sincronización.",
      "Push notifications are enabled on this device.":
          "Las notificaciones push están activadas en este dispositivo.",
      "Push notifications could not be enabled: ":
          "No se pudieron activar las notificaciones push: ",
      "Interrupted": "Interrumpida",
      "Active": "Activa",
      "Success": "Correcta",
      "PERSONAL": "PERSONAL",
      "Create a profile to save your preferred activity and network settings.":
          "Crea un perfil para guardar tu actividad y configuración de red preferidas.",
      "Save profile": "Guardar perfil",
      "Edit network profile": "Editar perfil de red",
      "Create network profile": "Crear perfil de red",
      "Choose another default profile before deleting this one.":
          "Elige otro perfil predeterminado antes de eliminar este.",
      "Secure tunnel": "Túnel seguro",
      "Tunnel Active": "Túnel activo",
      "Sierra Leone": "Sierra Leona",
      "United States": "Estados Unidos",
      "United Kingdom": "Reino Unido",
      "South Africa": "Sudáfrica",
      "South Korea": "Corea del Sur",
      "United Arab Emirates": "Emiratos Árabes Unidos",
      "Performance": "Rendimiento",
      "Reliability": "Fiabilidad",
      "Data efficient": "Eficiencia de datos",
      "Stability": "Estabilidad",
      "Low latency": "Baja latencia",
      "Low jitter": "Baja fluctuación",
      "High performance": "Alto rendimiento",
      "Bandwidth": "Ancho de banda",
      "Reliable connection": "Conexión fiable",
      "Hide password": "Ocultar contraseña",
      "Show password": "Mostrar contraseña",
      "State / Province / Region (Optional)":
          "Estado / Provincia / Región (opcional)",
      "Unable to create authentication account.":
          "No se pudo crear la cuenta de autenticación.",
      "Your current password is incorrect.":
          "La contraseña actual es incorrecta.",
      "Both the TCP and HTTPS reachability probes failed.":
          "Fallaron las pruebas de conectividad TCP y HTTPS.",
      "Gateway packet loss is not measured by the current Android probe service.":
          "El servicio de sondeo de Android actual no mide la pérdida de paquetes de la puerta de enlace.",
      "Internet reachability verified by TCP/HTTPS probes.":
          "La conectividad a Internet se verificó mediante pruebas TCP/HTTPS.",
      "Jitter requires repeated gateway RTT samples; that measurement is not available yet.":
          "La fluctuación requiere muestras RTT repetidas de la puerta de enlace; esa medición aún no está disponible.",
      "No active DēGlitch profile is recorded.":
          "No se ha registrado ningún perfil activo de DēGlitch.",
      "No fresh, trusted server-load measurement is currently exposed to this app.":
          "La aplicación no dispone actualmente de una medición reciente y fiable de la carga del servidor.",
      "TCP connection to 1.1.1.1:443 could not be timed.":
          "No se pudo medir el tiempo de conexión TCP a 1.1.1.1:443.",
      "The Android VPN status service did not return a result.":
          "El servicio de estado VPN de Android no devolvió ningún resultado.",
      "Preference saved on this device. Account sync is not available yet.":
          "Preferencia guardada en este dispositivo. La sincronización de la cuenta aún no está disponible.",
      "Preference saved to your account.": "Preferencia guardada en tu cuenta.",
      "Showing your saved device preferences. Cloud sync is temporarily unavailable.":
          "Se muestran las preferencias guardadas en el dispositivo. La sincronización en la nube no está disponible temporalmente.",
      "Split Tunneling is not available until Android per-app routing is implemented.":
          "La tunelización dividida no estará disponible hasta implementar el enrutamiento por aplicación en Android.",
      "Enter the recipient UID.": "Introduce el UID del destinatario.",
      "Sign-in and security": "Inicio de sesión y seguridad",
      "Balance throughput and stable playback.":
          "Equilibra el rendimiento y la reproducción estable.",
      "Balanced · Data efficient": "Equilibrado · Ahorro de datos",
      "Bandwidth · Stability": "Ancho de banda · Estabilidad",
      "Connection priorities": "Prioridades de conexión",
      "Favor predictable connectivity while moving.":
          "Prioriza una conectividad predecible mientras te desplazas.",
      "Favor reliable access to development tools.":
          "Prioriza el acceso fiable a las herramientas de desarrollo.",
      "Low latency · Low jitter": "Baja latencia · Baja fluctuación",
      "Prefer consistent quality for meetings and calls.":
          "Prioriza una calidad constante para reuniones y llamadas.",
      "Prioritize responsive connections for online play.":
          "Prioriza conexiones rápidas para jugar en línea.",
      "Showing your saved device preferences. Account sync will resume when Firestore owner access is available.":
          "Se muestran las preferencias guardadas en el dispositivo. La sincronización se reanudará cuando esté disponible el acceso de propietario de Firestore.",
      "Stability · Low packet loss": "Estabilidad · Baja pérdida de paquetes",
      "Stable · Low latency": "Estable · Baja latencia",
      "Support learning platforms and research sessions.":
          "Favorece las plataformas de aprendizaje y las sesiones de investigación.",
      "Test connection priorities": "Probar prioridades de conexión",
      "Testing current priorities…": "Probando las prioridades actuales…",
      "Use a balanced profile for everyday browsing.":
          "Usa un perfil equilibrado para la navegación diaria.",
      "Use priorities from a custom network profile.":
          "Usa las prioridades de un perfil de red personalizado.",
      "Your saved network-profile priorities":
          "Prioridades guardadas del perfil de red",
      "How do I change my activity profile?":
          "¿Cómo cambio mi perfil de actividad?",
      "How do I connect?": "¿Cómo me conecto?",
      "How is my data handled?": "¿Cómo se gestionan mis datos?",
      "Lite Mode is intended to reduce non-essential background work on constrained networks or devices. Its actual effect depends on which background tasks are enabled in the implementation.":
          "El modo Lite busca reducir tareas en segundo plano no esenciales en redes o dispositivos limitados. Su efecto depende de las tareas habilitadas.",
      "Open Home, import or select a supported local profile, then use the connection control. Follow any operating-system permission prompt. The status should reflect the underlying connection service.":
          "Abre Inicio, importa o selecciona un perfil local compatible y usa el control de conexión. Sigue los permisos del sistema operativo. El estado debe reflejar el servicio de conexión real.",
      "Open Profile & Settings or More, select Activity Preferences, choose an activity such as Gaming, Video Call, Streaming, Studying or Browsing, and save your preference.":
          "Abre Perfil y configuración o Más, selecciona Preferencias de actividad, elige una actividad como juegos, videollamadas, streaming, estudio o navegación y guarda tu preferencia.",
      "Open View Connection History to see the sessions recorded by the app. Session history is only available for periods and fields that have been saved by the configured history service.":
          "Abre Ver historial de conexiones para consultar las sesiones registradas por la aplicación. Solo están disponibles los periodos y campos guardados por el servicio de historial.",
      "Review Security & Privacy for available controls. The app should avoid storing secrets or unnecessary browsing content, and data retention depends on the storage features enabled.":
          "Revisa los controles disponibles en Seguridad y privacidad. La aplicación debe evitar almacenar secretos o contenido de navegación innecesario; la retención depende de las funciones de almacenamiento activadas.",
      "What does Lite Mode do?": "¿Qué hace el modo Lite?",
      "Where can I review past connections?":
          "¿Dónde puedo revisar conexiones anteriores?",
      "Your data": "Tus datos",
      "Connection protection": "Protección de conexión",
      "Data and diagnostics": "Datos y diagnósticos",
      "Diagnostic data preference": "Preferencia de datos de diagnóstico",
      "History retention preference":
          "Preferencia de conservación del historial",
      "Avoid collecting browsing content or unnecessary personal data":
          "Evita recopilar contenido de navegación o datos personales innecesarios",
      "Saved locally; account sync could not be completed.":
          "Guardado localmente; no se pudo completar la sincronización de la cuenta.",
      "Saved on this device. Account sync needs the Firestore security & privacy owner rule.":
          "Guardado en este dispositivo. La sincronización requiere la regla de propietario de seguridad y privacidad de Firestore.",
      "Network profile created.": "Perfil de red creado.",
      "Network profile updated.": "Perfil de red actualizado.",
      "Saved on this device. Account sync is not available yet.":
          "Guardado en este dispositivo. La sincronización de la cuenta aún no está disponible.",
      "Saved profiles": "Perfiles guardados",
      "Enter a profile name.": "Introduce un nombre para el perfil.",
      "3G/4G/5G · Data efficient": "3G/4G/5G · Eficiencia de datos",
      "Campus Wi-Fi · Reliability": "Wi-Fi del campus · Fiabilidad",
      "Low latency · High performance": "Baja latencia · Alto rendimiento",
      "Mobile Data": "Datos móviles",
      "Wi-Fi · Performance": "Wi-Fi · Rendimiento",
      "Your connectivity companion": "Tu compañero de conectividad",
      "Forecast API connection": "Conexión de la API de predicción",
      "Ask about connection quality, servers or settings":
          "Pregunta sobre la calidad de conexión, los servidores o la configuración",
      "DEVICE DATA": "DATOS DEL DISPOSITIVO",
      "Preview": "Vista previa",
      "SUGGESTED QUESTIONS": "PREGUNTAS SUGERIDAS",
      "You can also type your own question below.":
          "También puedes escribir tu propia pregunta a continuación.",
      "View servers": "Ver servidores",
      "Open diagnostics": "Abrir diagnósticos",
      "Run Diagnostics and review the measurements available on your device. Try another eligible endpoint only when its profile is configured, and compare results under similar network conditions.":
          "Ejecuta el diagnóstico y revisa las mediciones disponibles en tu dispositivo. Prueba otro punto de conexión solo si su perfil está configurado y compara los resultados en condiciones de red similares.",
    },
    "fr": <String, String>{
      "Preparing DēGlitch…": "Préparation de DēGlitch…",
      "DēGlitch could not finish starting": "DēGlitch n’a pas pu démarrer",
      "Check the app setup and try again.":
          "Vérifiez la configuration de l’application et réessayez.",
      "Retry": "Réessayer",
      "Return to account check": "Retour à la vérification du compte",
      "This destination is not registered yet":
          "Cette destination n’est pas encore enregistrée",
      "Sign out and restart": "Se déconnecter et redémarrer",
      "Sign in required after signing out.":
          "Connexion requise après la déconnexion.",
      "Change Password": "Changer le mot de passe",
      "Protect your account": "Protégez votre compte",
      "Confirm your current password before choosing a new one. Passwords are case-sensitive.":
          "Confirmez votre mot de passe actuel avant d’en choisir un nouveau. Les mots de passe sont sensibles à la casse.",
      "Update password": "Mettre à jour le mot de passe",
      "Password strength": "Force du mot de passe",
      "Password changes are not available for this sign-in method.":
          "Le changement de mot de passe n’est pas disponible pour cette méthode de connexion.",
      "Your password has been updated successfully.":
          "Votre mot de passe a été mis à jour.",
      "Clear connection history?": "Effacer l’historique des connexions ?",
      "Clear history": "Effacer l’historique",
      "Connection History": "Historique des connexions",
      "Recent sessions": "Sessions récentes",
      "Your connections at a glance": "Un aperçu de vos connexions",
      "Reset filters": "Réinitialiser les filtres",
      "SESSION DETAILS": "DÉTAILS DE LA SESSION",
      "Close": "Fermer",
      "Diagnostics": "Diagnostics",
      "Quick Access": "Accès rapide",
      "More": "Plus",
      "Your connectivity toolkit": "Vos outils de connectivité",
      "Manage tools, connection behavior and support.":
          "Gérez les outils, le comportement de la connexion et l’assistance.",
      "DēGlitch": "DēGlitch",
      "Detect. Adapt. Connect. · Release details in About DēGlitch.":
          "Détecter. S’adapter. Se connecter. · Détails dans À propos de DēGlitch.",
      "Soon": "Bientôt",
      "Create notification": "Créer une notification",
      "Publish an app announcement or send a personal account update.":
          "Publiez une annonce ou envoyez une mise à jour personnelle du compte.",
      "All users": "Tous les utilisateurs",
      "One user": "Un utilisateur",
      "General": "Général",
      "Maintenance": "Maintenance",
      "Security": "Sécurité",
      "Account": "Compte",
      "Product update": "Mise à jour du produit",
      "Publish": "Publier",
      "Notifications": "Notifications",
      "You": "Vous",
      "You're all caught up": "Vous êtes à jour",
      "There are no notifications right now. Announcements and updates for your account will appear here.":
          "Aucune notification pour le moment. Les annonces et les mises à jour de votre compte apparaîtront ici.",
      "Some notification sources could not be refreshed. Your inbox is still available.":
          "Certaines sources de notifications n’ont pas pu être actualisées. Votre boîte de réception reste disponible.",
      "Smarter Connectivity. Safer Tomorrow.":
          "Une connectivité plus intelligente. Un avenir plus sûr.",
      "Our purpose": "Notre objectif",
      "Latest release notes": "Notes de la dernière version",
      "Release information could not be refreshed. Showing the app information available on this device.":
          "Impossible d’actualiser les informations de version. Affichage des informations disponibles sur cet appareil.",
      "Core areas": "Fonctions principales",
      "Adaptive connectivity": "Connectivité adaptative",
      "Recommendations based on available context and measurements.":
          "Recommandations fondées sur le contexte et les mesures disponibles.",
      "Network health and diagnostics": "État du réseau et diagnostics",
      "Connection indicators and guided troubleshooting.":
          "Indicateurs de connexion et dépannage guidé.",
      "Activity and network profiles": "Profils d’activité et de réseau",
      "Preference presets for different activities and environments.":
          "Préférences prédéfinies selon les activités et les environnements.",
      "Security and privacy controls":
          "Contrôles de sécurité et de confidentialité",
      "User-facing controls designed around data minimization.":
          "Des contrôles conçus selon le principe de minimisation des données.",
      "Intended platform scope": "Périmètre des plateformes prévues",
      "Platform availability depends on implementation and verification for each operating system.":
          "La disponibilité dépend de l’implémentation et de la vérification sur chaque système d’exploitation.",
      "Information and policies": "Informations et politiques",
      "Privacy policy": "Politique de confidentialité",
      "Terms of use": "Conditions d’utilisation",
      "Open-source licenses": "Licences open source",
      "DēGlitch project": "Projet DēGlitch",
      "Built as a software engineering project":
          "Conçu comme un projet d’ingénierie logicielle",
      "© DēGlitch": "© DēGlitch",
      "Your account": "Votre compte",
      "Select your country": "Sélectionnez votre pays",
      "Your account information is stored securely in your DēGlitch profile.":
          "Les informations de votre compte sont stockées en toute sécurité dans votre profil DēGlitch.",
      "Choose your activity": "Choisissez votre activité",
      "Each profile expresses different connection priorities. DēGlitch can use these preferences when its recommendation service is connected.":
          "Chaque profil définit des priorités de connexion différentes. DēGlitch peut utiliser ces préférences lorsque le service de recommandation est connecté.",
      "Measurement details": "Détails des mesures",
      "Your preferences are saved to your account and guide advisory recommendations. They do not automatically switch VPN servers or start background monitoring.":
          "Vos préférences sont enregistrées dans votre compte et orientent les recommandations. Elles ne changent pas automatiquement de serveur VPN et ne lancent pas de surveillance en arrière-plan.",
      "How can we help?": "Comment pouvons-nous vous aider ?",
      "Find answers or get help with your connection.":
          "Trouvez des réponses ou obtenez de l’aide pour votre connexion.",
      "Tap to open": "Appuyez pour ouvrir",
      "Language Settings": "Paramètres de langue",
      "Choose Your Language": "Choisissez votre langue",
      "Select your preferred language. You can change this anytime.":
          "Choisissez votre langue préférée. Vous pouvez la modifier à tout moment.",
      "Save": "Enregistrer",
      "Delete profile?": "Supprimer le profil ?",
      "Connection profiles": "Profils de connexion",
      "Save preference presets for different places and activities.":
          "Enregistrez des préférences pour différents lieux et activités.",
      "Starter suggestions · saved to your DēGlitch account when available":
          "Suggestions de départ · enregistrées dans votre compte DēGlitch si possible",
      "Tap to select": "Appuyez pour sélectionner",
      "Set default": "Définir par défaut",
      "Your privacy, your control": "Votre confidentialité, votre contrôle",
      "Choose what DēGlitch should retain and review security controls available on your platform.":
          "Choisissez les données que DēGlitch doit conserver et consultez les contrôles de sécurité disponibles sur votre plateforme.",
      "Availability depends on operating-system APIs and the selected connectivity implementation. These controls do not enforce protection until connected to platform services.":
          "La disponibilité dépend des API du système et de l’implémentation de connectivité. Ces contrôles n’appliquent aucune protection tant qu’ils ne sont pas reliés aux services de la plateforme.",
      "Featured profile": "Profil à la une",
      "Other Available Profiles": "Autres profils disponibles",
      "All Available Profiles": "Tous les profils disponibles",
      "Recently used profiles": "Profils récemment utilisés",
      "No recent profiles yet": "Aucun profil récent pour le moment",
      "Connect to a profile and DēGlitch will add it here automatically.":
          "Connectez-vous à un profil et DēGlitch l’ajoutera ici automatiquement.",
      "Send message": "Envoyer le message",
      "AI Assistance": "Assistance IA",
      "Ask DēGlitch Assistant…": "Demander à l’assistant DēGlitch…",
      "Why is my connection slow?": "Pourquoi ma connexion est-elle lente ?",
      "Recommend a server": "Recommander un serveur",
      "Explain my diagnostics": "Expliquer mes diagnostics",
      "How can I save data?": "Comment économiser des données ?",
      "DēGlitch is a context-aware adaptive connectivity project designed to help users understand connection quality and choose appropriate connectivity settings based on available network conditions, device constraints and activity preferences.":
          "DēGlitch est un projet de connectivité adaptative et contextuelle qui aide à comprendre la qualité de la connexion et à choisir les réglages adaptés au réseau, à l’appareil et à l’activité.",
      "Delete": "Supprimer",
      "Current password": "Mot de passe actuel",
      "Enter your current password.": "Saisissez votre mot de passe actuel.",
      "New password": "Nouveau mot de passe",
      "Confirm new password": "Confirmer le nouveau mot de passe",
      "Use at least 12 characters.": "Utilisez au moins 12 caractères.",
      "Include at least one uppercase letter.":
          "Incluez au moins une majuscule.",
      "Include at least one lowercase letter.":
          "Incluez au moins une minuscule.",
      "Include at least one special character.":
          "Incluez au moins un caractère spécial.",
      "Choose a password different from your current one.":
          "Choisissez un mot de passe différent de l’actuel.",
      "Start typing to check password strength":
          "Commencez à saisir pour vérifier la robustesse",
      "Weak password": "Mot de passe faible",
      "Getting stronger": "En cours de renforcement",
      "Strong password": "Mot de passe robuste",
      "12+ characters": "12 caractères ou plus",
      "Special character": "Caractère spécial",
      "Different from current": "Différent de l’actuel",
      "Passwords match": "Les mots de passe correspondent",
      "Unknown location": "Emplacement inconnu",
      "This connection is currently active.":
          "Cette connexion est actuellement active.",
      "The session ended unexpectedly or its final status was not recorded.":
          "La session s’est terminée de façon inattendue ou son état final n’a pas été enregistré.",
      "Connection history cleared.":
          "L’historique des connexions a été effacé.",
      "Avg. measured health": "État moyen mesuré",
      "Total time": "Durée totale",
      "All time": "Depuis toujours",
      "7 days": "7 jours",
      "30 days": "30 jours",
      "No matching sessions": "Aucune session correspondante",
      "No connection history yet":
          "Aucun historique de connexion pour le moment",
      "Try another status or date range to see more sessions.":
          "Essayez un autre état ou une autre période pour afficher plus de sessions.",
      "Your saved connection sessions will appear here after you connect.":
          "Vos sessions enregistrées apparaîtront ici après votre connexion.",
      "Connection health": "État de la connexion",
      "Not measured": "Non mesuré",
      "Data received": "Données reçues",
      "Data sent": "Données envoyées",
      "Internet Connection": "Connexion Internet",
      "Packet Loss Test": "Test de perte de paquets",
      "TCP Connection Time": "Temps de connexion TCP",
      "Jitter Test": "Test de gigue",
      "Server Load": "Charge du serveur",
      "VPN Endpoint": "Point de terminaison VPN",
      "Running Tests...": "Tests en cours…",
      "Tests Cancelled": "Tests annulés",
      "Diagnostics Complete": "Diagnostics terminés",
      "This may take a few seconds": "Cela peut prendre quelques secondes",
      "You can run the diagnostics again":
          "Vous pouvez relancer les diagnostics",
      "Run Again": "Relancer",
      "Checking…": "Vérification…",
      "Checking tunnel status...": "Vérification de l’état du tunnel…",
      "Connected — internet verified": "Connecté — Internet vérifié",
      "Tunnel active — checking server response":
          "Tunnel actif — vérification de la réponse du serveur",
      "Auto-connect could not start. You can connect manually.":
          "La connexion automatique n’a pas pu démarrer. Vous pouvez vous connecter manuellement.",
      "Last handshake": "Dernière négociation",
      "Tunnel active": "Tunnel actif",
      "Server Recommendation": "Recommandation de serveur",
      "AI selects the best server for you":
          "L’IA choisit le meilleur serveur pour vous",
      "Run Diagnostics": "Lancer les diagnostics",
      "Check your connection health": "Vérifiez l’état de votre connexion",
      "View Connection History": "Voir l’historique des connexions",
      "See past connections": "Voir les connexions précédentes",
      "QUICK TOOLS": "OUTILS RAPIDES",
      "CONNECTION PREFERENCES": "PRÉFÉRENCES DE CONNEXION",
      "MORE OPTIONS": "PLUS D’OPTIONS",
      "Check connection": "Vérifier la connexion",
      "Find a better route": "Trouver un meilleur itinéraire",
      "Past sessions": "Sessions précédentes",
      "Auto-connect": "Connexion automatique",
      "Connect the last selected profile when DēGlitch opens":
          "Connecter le dernier profil sélectionné à l’ouverture de DēGlitch",
      "Lite Mode": "Mode Lite",
      "Reduce optional foreground polling and diagnostics checks":
          "Réduire les vérifications facultatives en premier plan et les diagnostics",
      "Data Saver": "Économiseur de données",
      "Reduce how often optional connection probes run":
          "Réduire la fréquence des sondes de connexion facultatives",
      "Not available until per-app routing is implemented":
          "Indisponible tant que le routage par application n’est pas implémenté",
      "Troubleshooting and FAQs": "Dépannage et FAQ",
      "Version, app information and credits":
          "Version, informations sur l’application et crédits",
      "Back": "Retour",
      "New conversation": "Nouvelle conversation",
      "Test API connection": "Tester la connexion API",
      "Audience": "Destinataires",
      "Recipient Firebase UID": "UID Firebase du destinataire",
      "Paste the recipient user UID":
          "Collez l’UID de l’utilisateur destinataire",
      "Category": "Catégorie",
      "Title": "Titre",
      "Message": "Message",
      "Enable push notifications": "Activer les notifications push",
      "About DēGlitch": "À propos de DēGlitch",
      "Account Information": "Informations du compte",
      "Change password": "Changer le mot de passe",
      "Update your sign-in credentials":
          "Mettez à jour vos identifiants de connexion",
      "Activity Preferences": "Préférences d’activité",
      "Prefer low latency": "Privilégier une faible latence",
      "Give response time higher weight":
          "Accorder plus de poids au temps de réponse",
      "Prefer stability": "Privilégier la stabilité",
      "Give consistency and low loss higher weight":
          "Accorder plus de poids à la régularité et à la faible perte",
      "Adaptive recommendations": "Recommandations adaptatives",
      "Allow suggestions to reflect this profile":
          "Autoriser les suggestions à tenir compte de ce profil",
      "Background checks": "Vérifications en arrière-plan",
      "Permit non-essential periodic checks":
          "Autoriser les vérifications périodiques non essentielles",
      "Run diagnostics": "Lancer les diagnostics",
      "Contact support": "Contacter l’assistance",
      "Search help articles": "Rechercher des articles d’aide",
      "No matching articles": "Aucun article correspondant",
      "Try another phrase or choose a different category.":
          "Essayez une autre expression ou choisissez une autre catégorie.",
      "Add profile": "Ajouter un profil",
      "Edit profile": "Modifier le profil",
      "Delete profile": "Supprimer le profil",
      "Network Profiles": "Profils réseau",
      "Security & Privacy": "Sécurité et confidentialité",
      "Kill switch": "Coupe-circuit",
      "Block traffic if the tunnel drops, where supported":
          "Bloquer le trafic si le tunnel est interrompu, lorsque cette fonction est prise en charge",
      "Secure DNS preference": "Préférence DNS sécurisée",
      "Prefer configured DNS protection when supported":
          "Privilégier la protection DNS configurée lorsqu’elle est prise en charge",
      "Minimize diagnostic data": "Réduire les données de diagnostic",
      "Clear history after 30 days": "Effacer l’historique après 30 jours",
      "Preference only until storage cleanup is integrated":
          "Préférence uniquement jusqu’à l’intégration du nettoyage du stockage",
      "App permissions": "Autorisations de l’application",
      "Review permissions requested by your device":
          "Consultez les autorisations demandées par votre appareil",
      "Privacy details": "Détails de confidentialité",
      "What is collected and why":
          "Quelles données sont collectées et pourquoi",
      "Export my data": "Exporter mes données",
      "Prepare a copy of available locally stored data":
          "Préparer une copie des données disponibles stockées localement",
      "Save changes": "Enregistrer les modifications",
      "Email address": "Adresse e-mail",
      "Country": "Pays",
      "Subject": "Objet",
      "Enter a subject.": "Saisissez un objet.",
      "Please provide at least 10 characters.":
          "Veuillez saisir au moins 10 caractères.",
      "Submit report": "Envoyer le rapport",
      "Send request": "Envoyer la demande",
      "Help & Support": "Aide et assistance",
      "Profile": "Profil",
      "Home": "Accueil",
      "Servers": "Serveurs",
      "Recommend": "Recommander",
      "History": "Historique",
      "Sessions": "Sessions",
      "Duration": "Durée",
      "Activity": "Activité",
      "Health": "État",
      "Started": "Début",
      "Activity profile": "Profil d’activité",
      "Profile name": "Nom du profil",
      "Short description": "Brève description",
      "Network preference": "Préférence réseau",
      "Create profile": "Créer un profil",
      "Use selected profile": "Utiliser le profil sélectionné",
      "Report a problem": "Signaler un problème",
      "Save preferences": "Enregistrer les préférences",
      "Select your country / region": "Sélectionnez votre pays/région",
      "No profiles yet": "Aucun profil pour le moment",
      "Unable to check your session": "Impossible de vérifier votre session",
      "Please check your connection and try again.":
          "Vérifiez votre connexion et réessayez.",
      "Checking your account role…": "Vérification du rôle de votre compte…",
      "We could not load your account role. Check your connection and try again.":
          "Impossible de charger le rôle de votre compte. Vérifiez votre connexion et réessayez.",
      "Account setup needs attention":
          "La configuration du compte nécessite votre attention",
      "Role route not configured": "La route du rôle n’est pas configurée",
      "Opening your DēGlitch workspace…": "Ouverture de votre espace DēGlitch…",
      "Sign out": "Se déconnecter",
      "Gaming": "Jeux",
      "Streaming": "Streaming",
      "Studying": "Études",
      "Working": "Travail",
      "Browsing": "Navigation",
      "Video Call": "Appel vidéo",
      "Wi-Fi": "Wi-Fi",
      "Mobile data": "Données mobiles",
      "Any available": "Tout réseau disponible",
      "The passwords do not match.": "Les mots de passe ne correspondent pas.",
      "Choose a stronger password.": "Choisissez un mot de passe plus robuste.",
      "Please sign in again, then retry changing your password.":
          "Reconnectez-vous, puis réessayez de modifier votre mot de passe.",
      "Check your internet connection and try again.":
          "Vérifiez votre connexion Internet et réessayez.",
      "Could not update your password.":
          "Impossible de mettre à jour le mot de passe.",
      "Enter a recipient UID.": "Saisissez l’UID du destinataire.",
      "Enter a title.": "Saisissez un titre.",
      "Enter a message.": "Saisissez un message.",
      "Enter your first name.": "Saisissez votre prénom.",
      "Enter your last name.": "Saisissez votre nom de famille.",
      "Please select your country.": "Veuillez sélectionner votre pays.",
      "Please select your country / region.":
          "Veuillez sélectionner votre pays/région.",
      "Not recorded": "Non enregistré",
      "Address received successfully.": "Adresse reçue avec succès.",
      "DēGlitch profile": "Profil DēGlitch",
      "DēGlitch user": "Utilisateur DēGlitch",
      "Just now": "À l’instant",
      "Account status": "État du compte",
      "Account type": "Type de compte",
      "Email verified": "E-mail vérifié",
      "Personal details": "Informations personnelles",
      "No email available": "Aucune adresse e-mail disponible",
      "Loading your account information…":
          "Chargement des informations du compte…",
      "Your account profile is not available.":
          "Le profil de votre compte est indisponible.",
      "Your account information has been saved.":
          "Les informations de votre compte ont été enregistrées.",
      "Phone number (optional)": "Numéro de téléphone (facultatif)",
      "First name": "Prénom",
      "Last name": "Nom de famille",
      "Account & connectivity": "Compte et connectivité",
      "Account & data": "Compte et données",
      "Billing & plan": "Facturation et forfait",
      "Bug report": "Rapport de bogue",
      "Getting started": "Pour commencer",
      "Frequently asked questions": "Foire aux questions",
      "Quick support": "Assistance rapide",
      "Help article": "Article d’aide",
      "Support request": "Demande d’assistance",
      "Your request has been submitted to DēGlitch support.":
          "Votre demande a été envoyée à l’assistance DēGlitch.",
      "We could not submit your request. Check the support_tickets Firestore owner rule and try again.":
          "Impossible d’envoyer la demande. Vérifiez la règle propriétaire Firestore de support_tickets et réessayez.",
      "Your saved profiles are not syncing right now. The screen remains available on this device.":
          "Vos profils enregistrés ne sont pas synchronisés pour le moment. L’écran reste disponible sur cet appareil.",
      "Starter profiles are saved locally. Enable the Firestore network_profiles owner rule to sync them.":
          "Les profils de départ sont enregistrés localement. Activez la règle propriétaire Firestore network_profiles pour les synchroniser.",
      "Profile saved on this device. Account sync requires the Firestore network_profiles owner rule.":
          "Profil enregistré sur cet appareil. La synchronisation du compte nécessite la règle propriétaire Firestore network_profiles.",
      "Profile removal is local only until Firestore permissions are updated.":
          "La suppression du profil reste locale jusqu’à la mise à jour des autorisations Firestore.",
      "Default profile saved locally; Firestore sync needs updated owner rules.":
          "Profil par défaut enregistré localement ; la synchronisation Firestore nécessite des règles propriétaire mises à jour.",
      "Profile selected. Account sync is unavailable until Firestore permissions are updated.":
          "Profil sélectionné. La synchronisation du compte est indisponible tant que les autorisations Firestore ne sont pas mises à jour.",
      "Showing DēGlitch help articles while new published articles are unavailable.":
          "Les articles d’aide DēGlitch sont affichés en attendant la disponibilité de nouveaux articles.",
      "Showing the built-in help articles. Published support content could not be refreshed.":
          "Affichage des articles d’aide intégrés. Impossible d’actualiser le contenu d’assistance publié.",
      "Showing the last saved device preferences. Firestore sync is currently unavailable.":
          "Affichage des dernières préférences enregistrées sur l’appareil. La synchronisation Firestore est indisponible.",
      "Showing your saved device preferences. Account sync is temporarily unavailable.":
          "Affichage de vos préférences enregistrées sur l’appareil. La synchronisation du compte est temporairement indisponible.",
      "Activity preferences saved successfully.":
          "Les préférences d’activité ont été enregistrées.",
      "Activity preference saved on this device. Account sync is unavailable until Firestore access is fixed.":
          "Préférence enregistrée sur cet appareil. La synchronisation sera disponible lorsque l’accès Firestore sera corrigé.",
      "Saved locally, but the connection test could not finish: ":
          "Enregistré localement, mais le test de connexion n’a pas pu aboutir : ",
      "Could not evaluate these priorities: ":
          "Impossible d’évaluer ces priorités : ",
      "Connection history is saved on this device. Account sync is temporarily unavailable.":
          "L’historique des connexions est enregistré sur cet appareil. La synchronisation du compte est temporairement indisponible.",
      "Showing your saved sessions on this device. Account sync is temporarily unavailable.":
          "Affichage des sessions enregistrées sur cet appareil. La synchronisation du compte est temporairement indisponible.",
      "Showing sessions saved on this device. They are not yet available to your other devices.":
          "Affichage des sessions enregistrées sur cet appareil. Elles ne sont pas encore disponibles sur vos autres appareils.",
      "Some recent sessions are still saved only on this device.":
          "Certaines sessions récentes sont encore enregistrées uniquement sur cet appareil.",
      "Showing the last saved sessions on this device while account sync reconnects.":
          "Affichage des dernières sessions enregistrées sur cet appareil pendant le rétablissement de la synchronisation.",
      "Push notifications are enabled on this device.":
          "Les notifications push sont activées sur cet appareil.",
      "Push notifications could not be enabled: ":
          "Impossible d’activer les notifications push : ",
      "Interrupted": "Interrompue",
      "Active": "Active",
      "Success": "Réussie",
      "PERSONAL": "PERSONNEL",
      "Create a profile to save your preferred activity and network settings.":
          "Créez un profil pour enregistrer vos préférences d’activité et de réseau.",
      "Save profile": "Enregistrer le profil",
      "Edit network profile": "Modifier le profil réseau",
      "Create network profile": "Créer un profil réseau",
      "Choose another default profile before deleting this one.":
          "Choisissez un autre profil par défaut avant de supprimer celui-ci.",
      "Secure tunnel": "Tunnel sécurisé",
      "Tunnel Active": "Tunnel actif",
      "Sierra Leone": "Sierra Leone",
      "United States": "États-Unis",
      "United Kingdom": "Royaume-Uni",
      "South Africa": "Afrique du Sud",
      "South Korea": "Corée du Sud",
      "United Arab Emirates": "Émirats arabes unis",
      "Performance": "Performance",
      "Reliability": "Fiabilité",
      "Data efficient": "Économie de données",
      "Stability": "Stabilité",
      "Low latency": "Faible latence",
      "Low jitter": "Faible gigue",
      "High performance": "Haute performance",
      "Bandwidth": "Bande passante",
      "Reliable connection": "Connexion fiable",
      "Hide password": "Masquer le mot de passe",
      "Show password": "Afficher le mot de passe",
      "State / Province / Region (Optional)":
          "État / Province / Région (facultatif)",
      "Unable to create authentication account.":
          "Impossible de créer le compte d’authentification.",
      "Your current password is incorrect.":
          "Votre mot de passe actuel est incorrect.",
      "Both the TCP and HTTPS reachability probes failed.":
          "Les tests d’accessibilité TCP et HTTPS ont échoué.",
      "Gateway packet loss is not measured by the current Android probe service.":
          "Le service de sonde Android actuel ne mesure pas la perte de paquets de la passerelle.",
      "Internet reachability verified by TCP/HTTPS probes.":
          "L’accès à Internet a été vérifié par des sondes TCP/HTTPS.",
      "Jitter requires repeated gateway RTT samples; that measurement is not available yet.":
          "La gigue nécessite plusieurs échantillons RTT de la passerelle ; cette mesure n’est pas encore disponible.",
      "No active DēGlitch profile is recorded.":
          "Aucun profil DēGlitch actif n’est enregistré.",
      "No fresh, trusted server-load measurement is currently exposed to this app.":
          "Aucune mesure récente et fiable de la charge du serveur n’est actuellement disponible dans l’application.",
      "TCP connection to 1.1.1.1:443 could not be timed.":
          "Impossible de mesurer le temps de connexion TCP à 1.1.1.1:443.",
      "The Android VPN status service did not return a result.":
          "Le service d’état VPN d’Android n’a renvoyé aucun résultat.",
      "Preference saved on this device. Account sync is not available yet.":
          "Préférence enregistrée sur cet appareil. La synchronisation du compte n’est pas encore disponible.",
      "Preference saved to your account.":
          "Préférence enregistrée dans votre compte.",
      "Showing your saved device preferences. Cloud sync is temporarily unavailable.":
          "Affichage des préférences enregistrées sur l’appareil. La synchronisation cloud est temporairement indisponible.",
      "Split Tunneling is not available until Android per-app routing is implemented.":
          "Le tunneling fractionné sera disponible lorsque le routage par application sera implémenté sur Android.",
      "Enter the recipient UID.": "Saisissez l’UID du destinataire.",
      "Sign-in and security": "Connexion et sécurité",
      "Balance throughput and stable playback.":
          "Équilibrer le débit et la stabilité de lecture.",
      "Balanced · Data efficient": "Équilibré · Économie de données",
      "Bandwidth · Stability": "Bande passante · Stabilité",
      "Connection priorities": "Priorités de connexion",
      "Favor predictable connectivity while moving.":
          "Privilégier une connectivité prévisible en déplacement.",
      "Favor reliable access to development tools.":
          "Privilégier un accès fiable aux outils de développement.",
      "Low latency · Low jitter": "Faible latence · Faible gigue",
      "Prefer consistent quality for meetings and calls.":
          "Privilégier une qualité constante pour les réunions et les appels.",
      "Prioritize responsive connections for online play.":
          "Privilégier les connexions réactives pour les jeux en ligne.",
      "Showing your saved device preferences. Account sync will resume when Firestore owner access is available.":
          "Affichage des préférences enregistrées sur l’appareil. La synchronisation reprendra lorsque l’accès propriétaire Firestore sera disponible.",
      "Stability · Low packet loss": "Stabilité · Faible perte de paquets",
      "Stable · Low latency": "Stable · Faible latence",
      "Support learning platforms and research sessions.":
          "Favoriser les plateformes d’apprentissage et les sessions de recherche.",
      "Test connection priorities": "Tester les priorités de connexion",
      "Testing current priorities…": "Test des priorités actuelles…",
      "Use a balanced profile for everyday browsing.":
          "Utiliser un profil équilibré pour la navigation quotidienne.",
      "Use priorities from a custom network profile.":
          "Utiliser les priorités d’un profil réseau personnalisé.",
      "Your saved network-profile priorities":
          "Priorités enregistrées du profil réseau",
      "How do I change my activity profile?":
          "Comment modifier mon profil d’activité ?",
      "How do I connect?": "Comment me connecter ?",
      "How is my data handled?": "Comment mes données sont-elles traitées ?",
      "Lite Mode is intended to reduce non-essential background work on constrained networks or devices. Its actual effect depends on which background tasks are enabled in the implementation.":
          "Le mode Lite vise à réduire les tâches d’arrière-plan non essentielles sur les réseaux ou appareils limités. Son effet dépend des tâches activées.",
      "Open Home, import or select a supported local profile, then use the connection control. Follow any operating-system permission prompt. The status should reflect the underlying connection service.":
          "Ouvrez Accueil, importez ou sélectionnez un profil local pris en charge, puis utilisez la commande de connexion. Suivez les demandes d’autorisation du système. Le statut doit refléter le service de connexion sous-jacent.",
      "Open Profile & Settings or More, select Activity Preferences, choose an activity such as Gaming, Video Call, Streaming, Studying or Browsing, and save your preference.":
          "Ouvrez Profil et paramètres ou Plus, sélectionnez Préférences d’activité, choisissez une activité (jeux, appel vidéo, streaming, études ou navigation), puis enregistrez votre préférence.",
      "Open View Connection History to see the sessions recorded by the app. Session history is only available for periods and fields that have been saved by the configured history service.":
          "Ouvrez Voir l’historique des connexions pour consulter les sessions enregistrées par l’application. Seules les périodes et les données sauvegardées par le service d’historique configuré sont disponibles.",
      "Review Security & Privacy for available controls. The app should avoid storing secrets or unnecessary browsing content, and data retention depends on the storage features enabled.":
          "Consultez les contrôles disponibles dans Sécurité et confidentialité. L’application doit éviter de stocker des secrets ou du contenu de navigation inutile ; la conservation dépend des fonctions de stockage activées.",
      "What does Lite Mode do?": "À quoi sert le mode Lite ?",
      "Where can I review past connections?":
          "Où consulter mes connexions précédentes ?",
      "Your data": "Vos données",
      "Connection protection": "Protection de la connexion",
      "Data and diagnostics": "Données et diagnostics",
      "Diagnostic data preference": "Préférence de données de diagnostic",
      "History retention preference":
          "Préférence de conservation de l’historique",
      "Avoid collecting browsing content or unnecessary personal data":
          "Éviter de collecter le contenu de navigation ou des données personnelles inutiles",
      "Saved locally; account sync could not be completed.":
          "Enregistré localement ; la synchronisation du compte n’a pas abouti.",
      "Saved on this device. Account sync needs the Firestore security & privacy owner rule.":
          "Enregistré sur cet appareil. La synchronisation nécessite la règle propriétaire Firestore de sécurité et confidentialité.",
      "Network profile created.": "Profil réseau créé.",
      "Network profile updated.": "Profil réseau mis à jour.",
      "Saved on this device. Account sync is not available yet.":
          "Enregistré sur cet appareil. La synchronisation du compte n’est pas encore disponible.",
      "Saved profiles": "Profils enregistrés",
      "Enter a profile name.": "Saisissez un nom de profil.",
      "3G/4G/5G · Data efficient": "3G/4G/5G · Économie de données",
      "Campus Wi-Fi · Reliability": "Wi-Fi du campus · Fiabilité",
      "Low latency · High performance": "Faible latence · Haute performance",
      "Mobile Data": "Données mobiles",
      "Wi-Fi · Performance": "Wi-Fi · Performance",
      "Your connectivity companion": "Votre compagnon de connectivité",
      "Forecast API connection": "Connexion à l’API de prévision",
      "Ask about connection quality, servers or settings":
          "Posez une question sur la qualité de connexion, les serveurs ou les paramètres",
      "DEVICE DATA": "DONNÉES DE L’APPAREIL",
      "Preview": "Aperçu",
      "SUGGESTED QUESTIONS": "QUESTIONS SUGGÉRÉES",
      "You can also type your own question below.":
          "Vous pouvez également saisir votre propre question ci-dessous.",
      "View servers": "Voir les serveurs",
      "Open diagnostics": "Ouvrir les diagnostics",
      "Run Diagnostics and review the measurements available on your device. Try another eligible endpoint only when its profile is configured, and compare results under similar network conditions.":
          "Lancez les diagnostics et consultez les mesures disponibles sur votre appareil. Essayez un autre point de terminaison admissible uniquement si son profil est configuré, puis comparez les résultats dans des conditions réseau similaires.",
    },
    "ru": <String, String>{
      "Preparing DēGlitch…": "Подготовка DēGlitch…",
      "DēGlitch could not finish starting": "Не удалось запустить DēGlitch",
      "Check the app setup and try again.":
          "Проверьте настройки приложения и повторите попытку.",
      "Retry": "Повторить",
      "Return to account check": "Вернуться к проверке аккаунта",
      "This destination is not registered yet":
          "Этот раздел ещё не зарегистрирован",
      "Sign out and restart": "Выйти и перезапустить",
      "Sign in required after signing out.":
          "После выхода необходимо войти снова.",
      "Change Password": "Изменить пароль",
      "Protect your account": "Защитите свой аккаунт",
      "Confirm your current password before choosing a new one. Passwords are case-sensitive.":
          "Подтвердите текущий пароль перед выбором нового. Пароль чувствителен к регистру.",
      "Update password": "Обновить пароль",
      "Password strength": "Надёжность пароля",
      "Password changes are not available for this sign-in method.":
          "Для этого способа входа смена пароля недоступна.",
      "Your password has been updated successfully.":
          "Ваш пароль успешно обновлён.",
      "Clear connection history?": "Очистить историю подключений?",
      "Clear history": "Очистить историю",
      "Connection History": "История подключений",
      "Recent sessions": "Недавние сеансы",
      "Your connections at a glance": "Обзор ваших подключений",
      "Reset filters": "Сбросить фильтры",
      "SESSION DETAILS": "ДЕТАЛИ СЕАНСА",
      "Close": "Закрыть",
      "Diagnostics": "Диагностика",
      "Quick Access": "Быстрый доступ",
      "More": "Ещё",
      "Your connectivity toolkit": "Ваш набор инструментов подключения",
      "Manage tools, connection behavior and support.":
          "Управляйте инструментами, подключением и поддержкой.",
      "DēGlitch": "DēGlitch",
      "Detect. Adapt. Connect. · Release details in About DēGlitch.":
          "Обнаруживай. Адаптируйся. Подключайся. · Версия в разделе «О DēGlitch».",
      "Soon": "Скоро",
      "Create notification": "Создать уведомление",
      "Publish an app announcement or send a personal account update.":
          "Опубликуйте объявление или отправьте личное обновление аккаунта.",
      "All users": "Все пользователи",
      "One user": "Один пользователь",
      "General": "Общее",
      "Maintenance": "Обслуживание",
      "Security": "Безопасность",
      "Account": "Аккаунт",
      "Product update": "Обновление продукта",
      "Publish": "Опубликовать",
      "Notifications": "Уведомления",
      "You": "Вы",
      "You're all caught up": "Вы просмотрели все уведомления",
      "There are no notifications right now. Announcements and updates for your account will appear here.":
          "Сейчас уведомлений нет. Здесь будут отображаться объявления и обновления аккаунта.",
      "Some notification sources could not be refreshed. Your inbox is still available.":
          "Не удалось обновить некоторые источники уведомлений. Входящие по-прежнему доступны.",
      "Smarter Connectivity. Safer Tomorrow.":
          "Умное подключение. Безопасное будущее.",
      "Our purpose": "Наша цель",
      "Latest release notes": "Примечания к последнему выпуску",
      "Release information could not be refreshed. Showing the app information available on this device.":
          "Не удалось обновить сведения о версии. Показана информация, доступная на этом устройстве.",
      "Core areas": "Основные разделы",
      "Adaptive connectivity": "Адаптивное подключение",
      "Recommendations based on available context and measurements.":
          "Рекомендации на основе доступного контекста и измерений.",
      "Network health and diagnostics": "Состояние сети и диагностика",
      "Connection indicators and guided troubleshooting.":
          "Показатели подключения и пошаговое устранение неполадок.",
      "Activity and network profiles": "Профили активности и сети",
      "Preference presets for different activities and environments.":
          "Предустановки для разных занятий и условий сети.",
      "Security and privacy controls":
          "Настройки безопасности и конфиденциальности",
      "User-facing controls designed around data minimization.":
          "Пользовательские настройки с принципом минимизации данных.",
      "Intended platform scope": "Предполагаемые платформы",
      "Platform availability depends on implementation and verification for each operating system.":
          "Доступность зависит от реализации и проверки на каждой операционной системе.",
      "Information and policies": "Информация и политики",
      "Privacy policy": "Политика конфиденциальности",
      "Terms of use": "Условия использования",
      "Open-source licenses": "Лицензии открытого ПО",
      "DēGlitch project": "Проект DēGlitch",
      "Built as a software engineering project":
          "Создано как проект по разработке программного обеспечения",
      "© DēGlitch": "© DēGlitch",
      "Your account": "Ваш аккаунт",
      "Select your country": "Выберите страну",
      "Your account information is stored securely in your DēGlitch profile.":
          "Данные аккаунта безопасно хранятся в вашем профиле DēGlitch.",
      "Choose your activity": "Выберите занятие",
      "Each profile expresses different connection priorities. DēGlitch can use these preferences when its recommendation service is connected.":
          "Каждый профиль задаёт свои приоритеты подключения. DēGlitch сможет использовать их при подключённой службе рекомендаций.",
      "Measurement details": "Сведения об измерениях",
      "Your preferences are saved to your account and guide advisory recommendations. They do not automatically switch VPN servers or start background monitoring.":
          "Настройки сохраняются в аккаунте и используются для рекомендаций. Они не переключают VPN-серверы автоматически и не запускают фоновый мониторинг.",
      "How can we help?": "Чем мы можем помочь?",
      "Find answers or get help with your connection.":
          "Найдите ответы или получите помощь с подключением.",
      "Tap to open": "Нажмите, чтобы открыть",
      "Language Settings": "Настройки языка",
      "Choose Your Language": "Выберите язык",
      "Select your preferred language. You can change this anytime.":
          "Выберите предпочитаемый язык. Его можно изменить в любое время.",
      "Save": "Сохранить",
      "Delete profile?": "Удалить профиль?",
      "Connection profiles": "Профили подключения",
      "Save preference presets for different places and activities.":
          "Сохраняйте настройки для разных мест и занятий.",
      "Starter suggestions · saved to your DēGlitch account when available":
          "Начальные предложения · сохраняются в аккаунте DēGlitch при доступности",
      "Tap to select": "Нажмите, чтобы выбрать",
      "Set default": "Установить по умолчанию",
      "Your privacy, your control":
          "Ваша конфиденциальность — под вашим контролем",
      "Choose what DēGlitch should retain and review security controls available on your platform.":
          "Выберите, что DēGlitch должен хранить, и просмотрите доступные средства защиты.",
      "Availability depends on operating-system APIs and the selected connectivity implementation. These controls do not enforce protection until connected to platform services.":
          "Доступность зависит от API ОС и реализации подключения. Эти настройки не обеспечивают защиту до подключения к службам платформы.",
      "Featured profile": "Рекомендуемый профиль",
      "Other Available Profiles": "Другие доступные профили",
      "All Available Profiles": "Все доступные профили",
      "Recently used profiles": "Недавно использованные профили",
      "No recent profiles yet": "Пока нет недавних профилей",
      "Connect to a profile and DēGlitch will add it here automatically.":
          "Подключитесь к профилю, и DēGlitch автоматически добавит его сюда.",
      "Send message": "Отправить сообщение",
      "AI Assistance": "Помощь ИИ",
      "Ask DēGlitch Assistant…": "Спросить помощника DēGlitch…",
      "Why is my connection slow?": "Почему моё соединение медленное?",
      "Recommend a server": "Рекомендовать сервер",
      "Explain my diagnostics": "Объяснить результаты диагностики",
      "How can I save data?": "Как экономить трафик?",
      "DēGlitch is a context-aware adaptive connectivity project designed to help users understand connection quality and choose appropriate connectivity settings based on available network conditions, device constraints and activity preferences.":
          "DēGlitch — проект адаптивного подключения с учётом контекста. Он помогает оценивать качество соединения и выбирать настройки с учётом сети, устройства и занятий.",
      "Delete": "Удалить",
      "Current password": "Текущий пароль",
      "Enter your current password.": "Введите текущий пароль.",
      "New password": "Новый пароль",
      "Confirm new password": "Подтвердите новый пароль",
      "Use at least 12 characters.": "Используйте не менее 12 символов.",
      "Include at least one uppercase letter.":
          "Добавьте хотя бы одну заглавную букву.",
      "Include at least one lowercase letter.":
          "Добавьте хотя бы одну строчную букву.",
      "Include at least one special character.":
          "Добавьте хотя бы один специальный символ.",
      "Choose a password different from your current one.":
          "Выберите пароль, отличный от текущего.",
      "Start typing to check password strength":
          "Начните вводить пароль, чтобы проверить его надёжность",
      "Weak password": "Слабый пароль",
      "Getting stronger": "Становится надёжнее",
      "Strong password": "Надёжный пароль",
      "12+ characters": "12+ символов",
      "Special character": "Специальный символ",
      "Different from current": "Отличается от текущего",
      "Passwords match": "Пароли совпадают",
      "Unknown location": "Неизвестное местоположение",
      "This connection is currently active.": "Это подключение активно.",
      "The session ended unexpectedly or its final status was not recorded.":
          "Сеанс завершился неожиданно или его итоговый статус не был записан.",
      "Connection history cleared.": "История подключений очищена.",
      "Avg. measured health": "Средняя оценка состояния",
      "Total time": "Общее время",
      "All time": "За всё время",
      "7 days": "7 дней",
      "30 days": "30 дней",
      "No matching sessions": "Нет подходящих сеансов",
      "No connection history yet": "История подключений пока пуста",
      "Try another status or date range to see more sessions.":
          "Выберите другой статус или диапазон дат, чтобы увидеть больше сеансов.",
      "Your saved connection sessions will appear here after you connect.":
          "После подключения здесь появятся сохранённые сеансы.",
      "Connection health": "Состояние подключения",
      "Not measured": "Не измерено",
      "Data received": "Получено данных",
      "Data sent": "Отправлено данных",
      "Internet Connection": "Подключение к интернету",
      "Packet Loss Test": "Тест потери пакетов",
      "TCP Connection Time": "Время TCP-подключения",
      "Jitter Test": "Тест джиттера",
      "Server Load": "Нагрузка сервера",
      "VPN Endpoint": "Конечная точка VPN",
      "Running Tests...": "Выполнение тестов…",
      "Tests Cancelled": "Тесты отменены",
      "Diagnostics Complete": "Диагностика завершена",
      "This may take a few seconds": "Это может занять несколько секунд",
      "You can run the diagnostics again":
          "Вы можете запустить диагностику снова",
      "Run Again": "Запустить снова",
      "Checking…": "Проверка…",
      "Checking tunnel status...": "Проверка состояния туннеля…",
      "Connected — internet verified": "Подключено — интернет проверен",
      "Tunnel active — checking server response":
          "Туннель активен — проверка ответа сервера",
      "Auto-connect could not start. You can connect manually.":
          "Не удалось запустить автоподключение. Вы можете подключиться вручную.",
      "Last handshake": "Последнее рукопожатие",
      "Tunnel active": "Туннель активен",
      "Server Recommendation": "Рекомендация сервера",
      "AI selects the best server for you":
          "ИИ подбирает для вас лучший сервер",
      "Run Diagnostics": "Запустить диагностику",
      "Check your connection health": "Проверьте состояние подключения",
      "View Connection History": "Посмотреть историю подключений",
      "See past connections": "Посмотреть предыдущие подключения",
      "QUICK TOOLS": "БЫСТРЫЕ ИНСТРУМЕНТЫ",
      "CONNECTION PREFERENCES": "ПАРАМЕТРЫ ПОДКЛЮЧЕНИЯ",
      "MORE OPTIONS": "ДРУГИЕ ПАРАМЕТРЫ",
      "Check connection": "Проверить подключение",
      "Find a better route": "Найти более удачный маршрут",
      "Past sessions": "Предыдущие сеансы",
      "Auto-connect": "Автоподключение",
      "Connect the last selected profile when DēGlitch opens":
          "Подключать последний выбранный профиль при запуске DēGlitch",
      "Lite Mode": "Лёгкий режим",
      "Reduce optional foreground polling and diagnostics checks":
          "Сокращает необязательные фоновые опросы и проверки диагностики",
      "Data Saver": "Экономия трафика",
      "Reduce how often optional connection probes run":
          "Сокращает частоту необязательных проверок подключения",
      "Not available until per-app routing is implemented":
          "Недоступно до реализации маршрутизации для отдельных приложений",
      "Troubleshooting and FAQs": "Устранение неполадок и вопросы",
      "Version, app information and credits":
          "Версия, сведения о приложении и благодарности",
      "Back": "Назад",
      "New conversation": "Новый диалог",
      "Test API connection": "Проверить подключение API",
      "Audience": "Аудитория",
      "Recipient Firebase UID": "Firebase UID получателя",
      "Paste the recipient user UID": "Вставьте UID пользователя-получателя",
      "Category": "Категория",
      "Title": "Заголовок",
      "Message": "Сообщение",
      "Enable push notifications": "Включить push-уведомления",
      "About DēGlitch": "О DēGlitch",
      "Account Information": "Данные аккаунта",
      "Change password": "Изменить пароль",
      "Update your sign-in credentials": "Обновите данные для входа",
      "Activity Preferences": "Настройки активности",
      "Prefer low latency": "Предпочитать низкую задержку",
      "Give response time higher weight": "Повысить приоритет времени отклика",
      "Prefer stability": "Предпочитать стабильность",
      "Give consistency and low loss higher weight":
          "Повысить приоритет стабильности и низкой потери пакетов",
      "Adaptive recommendations": "Адаптивные рекомендации",
      "Allow suggestions to reflect this profile":
          "Разрешить учитывать этот профиль в рекомендациях",
      "Background checks": "Фоновые проверки",
      "Permit non-essential periodic checks":
          "Разрешить необязательные периодические проверки",
      "Run diagnostics": "Запустить диагностику",
      "Contact support": "Связаться с поддержкой",
      "Search help articles": "Поиск статей справки",
      "No matching articles": "Подходящих статей нет",
      "Try another phrase or choose a different category.":
          "Попробуйте другую фразу или выберите другую категорию.",
      "Add profile": "Добавить профиль",
      "Edit profile": "Изменить профиль",
      "Delete profile": "Удалить профиль",
      "Network Profiles": "Сетевые профили",
      "Security & Privacy": "Безопасность и конфиденциальность",
      "Kill switch": "Аварийное отключение трафика",
      "Block traffic if the tunnel drops, where supported":
          "Блокировать трафик при разрыве туннеля, если поддерживается",
      "Secure DNS preference": "Настройка защищённого DNS",
      "Prefer configured DNS protection when supported":
          "Использовать настроенную защиту DNS, если она поддерживается",
      "Minimize diagnostic data": "Минимизировать диагностические данные",
      "Clear history after 30 days": "Очищать историю через 30 дней",
      "Preference only until storage cleanup is integrated":
          "Только настройка до интеграции очистки хранилища",
      "App permissions": "Разрешения приложения",
      "Review permissions requested by your device":
          "Проверьте разрешения, запрошенные устройством",
      "Privacy details": "Сведения о конфиденциальности",
      "What is collected and why": "Какие данные собираются и зачем",
      "Export my data": "Экспортировать мои данные",
      "Prepare a copy of available locally stored data":
          "Подготовить копию доступных локально сохранённых данных",
      "Save changes": "Сохранить изменения",
      "Email address": "Адрес электронной почты",
      "Country": "Страна",
      "Subject": "Тема",
      "Enter a subject.": "Введите тему.",
      "Please provide at least 10 characters.": "Введите не менее 10 символов.",
      "Submit report": "Отправить отчёт",
      "Send request": "Отправить запрос",
      "Help & Support": "Помощь и поддержка",
      "Profile": "Профиль",
      "Home": "Главная",
      "Servers": "Серверы",
      "Recommend": "Рекомендовать",
      "History": "История",
      "Sessions": "Сеансы",
      "Duration": "Длительность",
      "Activity": "Активность",
      "Health": "Состояние",
      "Started": "Начало",
      "Activity profile": "Профиль активности",
      "Profile name": "Название профиля",
      "Short description": "Краткое описание",
      "Network preference": "Сетевые предпочтения",
      "Create profile": "Создать профиль",
      "Use selected profile": "Использовать выбранный профиль",
      "Report a problem": "Сообщить о проблеме",
      "Save preferences": "Сохранить настройки",
      "Select your country / region": "Выберите страну или регион",
      "No profiles yet": "Пока нет профилей",
      "Unable to check your session": "Не удалось проверить сеанс",
      "Please check your connection and try again.":
          "Проверьте подключение и повторите попытку.",
      "Checking your account role…": "Проверка роли аккаунта…",
      "We could not load your account role. Check your connection and try again.":
          "Не удалось загрузить роль аккаунта. Проверьте подключение и повторите попытку.",
      "Account setup needs attention": "Требуется проверить настройки аккаунта",
      "Role route not configured": "Маршрут роли не настроен",
      "Opening your DēGlitch workspace…":
          "Открытие рабочего пространства DēGlitch…",
      "Sign out": "Выйти",
      "Gaming": "Игры",
      "Streaming": "Стриминг",
      "Studying": "Учёба",
      "Working": "Работа",
      "Browsing": "Просмотр",
      "Video Call": "Видеозвонок",
      "Wi-Fi": "Wi-Fi",
      "Mobile data": "Мобильные данные",
      "Any available": "Любая доступная сеть",
      "The passwords do not match.": "Пароли не совпадают.",
      "Choose a stronger password.": "Выберите более надёжный пароль.",
      "Please sign in again, then retry changing your password.":
          "Войдите снова, затем повторите попытку смены пароля.",
      "Check your internet connection and try again.":
          "Проверьте подключение к интернету и повторите попытку.",
      "Could not update your password.": "Не удалось обновить пароль.",
      "Enter a recipient UID.": "Введите UID получателя.",
      "Enter a title.": "Введите заголовок.",
      "Enter a message.": "Введите сообщение.",
      "Enter your first name.": "Введите имя.",
      "Enter your last name.": "Введите фамилию.",
      "Please select your country.": "Выберите страну.",
      "Please select your country / region.": "Выберите страну или регион.",
      "Not recorded": "Не записано",
      "Address received successfully.": "Адрес успешно получен.",
      "DēGlitch profile": "Профиль DēGlitch",
      "DēGlitch user": "Пользователь DēGlitch",
      "Just now": "Только что",
      "Account status": "Статус аккаунта",
      "Account type": "Тип аккаунта",
      "Email verified": "Электронная почта подтверждена",
      "Personal details": "Личные данные",
      "No email available": "Электронная почта недоступна",
      "Loading your account information…": "Загрузка данных аккаунта…",
      "Your account profile is not available.": "Профиль аккаунта недоступен.",
      "Your account information has been saved.": "Данные аккаунта сохранены.",
      "Phone number (optional)": "Номер телефона (необязательно)",
      "First name": "Имя",
      "Last name": "Фамилия",
      "Account & connectivity": "Аккаунт и подключение",
      "Account & data": "Аккаунт и данные",
      "Billing & plan": "Оплата и тариф",
      "Bug report": "Сообщение об ошибке",
      "Getting started": "Начало работы",
      "Frequently asked questions": "Часто задаваемые вопросы",
      "Quick support": "Быстрая помощь",
      "Help article": "Статья справки",
      "Support request": "Запрос в поддержку",
      "Your request has been submitted to DēGlitch support.":
          "Ваш запрос отправлен в службу поддержки DēGlitch.",
      "We could not submit your request. Check the support_tickets Firestore owner rule and try again.":
          "Не удалось отправить запрос. Проверьте правило владельца Firestore для support_tickets и повторите попытку.",
      "Your saved profiles are not syncing right now. The screen remains available on this device.":
          "Сохранённые профили сейчас не синхронизируются. Экран доступен на этом устройстве.",
      "Starter profiles are saved locally. Enable the Firestore network_profiles owner rule to sync them.":
          "Стартовые профили сохранены локально. Включите правило владельца Firestore network_profiles для синхронизации.",
      "Profile saved on this device. Account sync requires the Firestore network_profiles owner rule.":
          "Профиль сохранён на устройстве. Для синхронизации аккаунта требуется правило владельца Firestore network_profiles.",
      "Profile removal is local only until Firestore permissions are updated.":
          "Удаление профиля будет локальным до обновления разрешений Firestore.",
      "Default profile saved locally; Firestore sync needs updated owner rules.":
          "Профиль по умолчанию сохранён локально; для синхронизации Firestore нужны обновлённые правила владельца.",
      "Profile selected. Account sync is unavailable until Firestore permissions are updated.":
          "Профиль выбран. Синхронизация аккаунта недоступна до обновления разрешений Firestore.",
      "Showing DēGlitch help articles while new published articles are unavailable.":
          "Показываются статьи справки DēGlitch, пока новые опубликованные статьи недоступны.",
      "Showing the built-in help articles. Published support content could not be refreshed.":
          "Показываются встроенные статьи справки. Не удалось обновить опубликованные материалы поддержки.",
      "Showing the last saved device preferences. Firestore sync is currently unavailable.":
          "Показаны последние настройки, сохранённые на устройстве. Синхронизация Firestore сейчас недоступна.",
      "Showing your saved device preferences. Account sync is temporarily unavailable.":
          "Показаны настройки, сохранённые на устройстве. Синхронизация аккаунта временно недоступна.",
      "Activity preferences saved successfully.":
          "Настройки активности успешно сохранены.",
      "Activity preference saved on this device. Account sync is unavailable until Firestore access is fixed.":
          "Настройка сохранена на устройстве. Синхронизация станет доступна после исправления доступа к Firestore.",
      "Saved locally, but the connection test could not finish: ":
          "Сохранено локально, но проверку подключения не удалось завершить: ",
      "Could not evaluate these priorities: ":
          "Не удалось оценить эти приоритеты: ",
      "Connection history is saved on this device. Account sync is temporarily unavailable.":
          "История подключений сохранена на устройстве. Синхронизация аккаунта временно недоступна.",
      "Showing your saved sessions on this device. Account sync is temporarily unavailable.":
          "Показаны сеансы, сохранённые на устройстве. Синхронизация аккаунта временно недоступна.",
      "Showing sessions saved on this device. They are not yet available to your other devices.":
          "Показаны сеансы, сохранённые на этом устройстве. На других устройствах они пока недоступны.",
      "Some recent sessions are still saved only on this device.":
          "Некоторые недавние сеансы сохранены только на этом устройстве.",
      "Showing the last saved sessions on this device while account sync reconnects.":
          "Показаны последние сеансы на устройстве, пока синхронизация аккаунта восстанавливается.",
      "Push notifications are enabled on this device.":
          "На этом устройстве включены push-уведомления.",
      "Push notifications could not be enabled: ":
          "Не удалось включить push-уведомления: ",
      "Interrupted": "Прервано",
      "Active": "Активно",
      "Success": "Успешно",
      "PERSONAL": "ЛИЧНОЕ",
      "Create a profile to save your preferred activity and network settings.":
          "Создайте профиль, чтобы сохранить предпочтения активности и сети.",
      "Save profile": "Сохранить профиль",
      "Edit network profile": "Изменить сетевой профиль",
      "Create network profile": "Создать сетевой профиль",
      "Choose another default profile before deleting this one.":
          "Перед удалением выберите другой профиль по умолчанию.",
      "Secure tunnel": "Защищённый туннель",
      "Tunnel Active": "Туннель активен",
      "Sierra Leone": "Сьерра-Леоне",
      "United States": "США",
      "United Kingdom": "Великобритания",
      "South Africa": "Южная Африка",
      "South Korea": "Южная Корея",
      "United Arab Emirates": "ОАЭ",
      "Performance": "Производительность",
      "Reliability": "Надёжность",
      "Data efficient": "Экономия трафика",
      "Stability": "Стабильность",
      "Low latency": "Низкая задержка",
      "Low jitter": "Низкий джиттер",
      "High performance": "Высокая производительность",
      "Bandwidth": "Пропускная способность",
      "Reliable connection": "Надёжное подключение",
      "Hide password": "Скрыть пароль",
      "Show password": "Показать пароль",
      "State / Province / Region (Optional)":
          "Штат / провинция / регион (необязательно)",
      "Unable to create authentication account.":
          "Не удалось создать аккаунт аутентификации.",
      "Your current password is incorrect.": "Текущий пароль указан неверно.",
      "Both the TCP and HTTPS reachability probes failed.":
          "Проверки доступности TCP и HTTPS завершились неудачно.",
      "Gateway packet loss is not measured by the current Android probe service.":
          "Текущая служба проверки Android не измеряет потерю пакетов на шлюзе.",
      "Internet reachability verified by TCP/HTTPS probes.":
          "Доступность интернета подтверждена проверками TCP/HTTPS.",
      "Jitter requires repeated gateway RTT samples; that measurement is not available yet.":
          "Для измерения джиттера нужны повторные значения RTT шлюза; пока эти данные недоступны.",
      "No active DēGlitch profile is recorded.":
          "Активный профиль DēGlitch не зарегистрирован.",
      "No fresh, trusted server-load measurement is currently exposed to this app.":
          "В приложении сейчас нет свежих и достоверных данных о нагрузке сервера.",
      "TCP connection to 1.1.1.1:443 could not be timed.":
          "Не удалось измерить время TCP-подключения к 1.1.1.1:443.",
      "The Android VPN status service did not return a result.":
          "Служба состояния VPN Android не вернула результат.",
      "Preference saved on this device. Account sync is not available yet.":
          "Настройка сохранена на устройстве. Синхронизация аккаунта пока недоступна.",
      "Preference saved to your account.": "Настройка сохранена в аккаунте.",
      "Showing your saved device preferences. Cloud sync is temporarily unavailable.":
          "Показаны настройки, сохранённые на устройстве. Облачная синхронизация временно недоступна.",
      "Split Tunneling is not available until Android per-app routing is implemented.":
          "Раздельное туннелирование будет доступно после реализации маршрутизации по приложениям на Android.",
      "Enter the recipient UID.": "Введите UID получателя.",
      "Sign-in and security": "Вход и безопасность",
      "Balance throughput and stable playback.":
          "Баланс пропускной способности и стабильного воспроизведения.",
      "Balanced · Data efficient": "Сбалансированный · Экономия трафика",
      "Bandwidth · Stability": "Пропускная способность · Стабильность",
      "Connection priorities": "Приоритеты подключения",
      "Favor predictable connectivity while moving.":
          "Предпочитать предсказуемое подключение в движении.",
      "Favor reliable access to development tools.":
          "Предпочитать надёжный доступ к инструментам разработки.",
      "Low latency · Low jitter": "Низкая задержка · Низкий джиттер",
      "Prefer consistent quality for meetings and calls.":
          "Предпочитать стабильное качество для встреч и звонков.",
      "Prioritize responsive connections for online play.":
          "Предпочитать отзывчивое подключение для онлайн-игр.",
      "Showing your saved device preferences. Account sync will resume when Firestore owner access is available.":
          "Показаны настройки, сохранённые на устройстве. Синхронизация возобновится после восстановления доступа владельца Firestore.",
      "Stability · Low packet loss": "Стабильность · Низкая потеря пакетов",
      "Stable · Low latency": "Стабильность · Низкая задержка",
      "Support learning platforms and research sessions.":
          "Поддерживать учебные платформы и исследовательские занятия.",
      "Test connection priorities": "Проверить приоритеты подключения",
      "Testing current priorities…": "Проверка текущих приоритетов…",
      "Use a balanced profile for everyday browsing.":
          "Использовать сбалансированный профиль для повседневного просмотра.",
      "Use priorities from a custom network profile.":
          "Использовать приоритеты пользовательского сетевого профиля.",
      "Your saved network-profile priorities":
          "Сохранённые приоритеты сетевого профиля",
      "How do I change my activity profile?":
          "Как изменить профиль активности?",
      "How do I connect?": "Как подключиться?",
      "How is my data handled?": "Как обрабатываются мои данные?",
      "Lite Mode is intended to reduce non-essential background work on constrained networks or devices. Its actual effect depends on which background tasks are enabled in the implementation.":
          "Лёгкий режим предназначен для сокращения необязательной фоновой работы на ограниченных сетях или устройствах. Эффект зависит от включённых фоновых задач.",
      "Open Home, import or select a supported local profile, then use the connection control. Follow any operating-system permission prompt. The status should reflect the underlying connection service.":
          "Откройте главную страницу, импортируйте или выберите поддерживаемый локальный профиль и используйте элемент управления подключением. Выполните запросы разрешений ОС. Статус должен отражать состояние службы подключения.",
      "Open Profile & Settings or More, select Activity Preferences, choose an activity such as Gaming, Video Call, Streaming, Studying or Browsing, and save your preference.":
          "Откройте «Профиль и настройки» или «Ещё», выберите «Настройки активности», укажите занятие (игры, видеозвонки, потоковое видео, учёба или просмотр) и сохраните настройку.",
      "Open View Connection History to see the sessions recorded by the app. Session history is only available for periods and fields that have been saved by the configured history service.":
          "Откройте историю подключений, чтобы увидеть сеансы, записанные приложением. Доступны только периоды и поля, сохранённые настроенной службой истории.",
      "Review Security & Privacy for available controls. The app should avoid storing secrets or unnecessary browsing content, and data retention depends on the storage features enabled.":
          "Проверьте доступные настройки в разделе «Безопасность и конфиденциальность». Приложение должно избегать хранения секретов и ненужных данных просмотра; срок хранения зависит от включённых функций.",
      "What does Lite Mode do?": "Что делает лёгкий режим?",
      "Where can I review past connections?":
          "Где посмотреть предыдущие подключения?",
      "Your data": "Ваши данные",
      "Connection protection": "Защита подключения",
      "Data and diagnostics": "Данные и диагностика",
      "Diagnostic data preference": "Настройка диагностических данных",
      "History retention preference": "Настройка хранения истории",
      "Avoid collecting browsing content or unnecessary personal data":
          "Не собирать содержимое просмотра и ненужные персональные данные",
      "Saved locally; account sync could not be completed.":
          "Сохранено локально; не удалось завершить синхронизацию аккаунта.",
      "Saved on this device. Account sync needs the Firestore security & privacy owner rule.":
          "Сохранено на устройстве. Для синхронизации требуется правило владельца Firestore для безопасности и конфиденциальности.",
      "Network profile created.": "Сетевой профиль создан.",
      "Network profile updated.": "Сетевой профиль обновлён.",
      "Saved on this device. Account sync is not available yet.":
          "Сохранено на устройстве. Синхронизация аккаунта пока недоступна.",
      "Saved profiles": "Сохранённые профили",
      "Enter a profile name.": "Введите название профиля.",
      "3G/4G/5G · Data efficient": "3G/4G/5G · Экономия трафика",
      "Campus Wi-Fi · Reliability": "Университетский Wi-Fi · Надёжность",
      "Low latency · High performance":
          "Низкая задержка · Высокая производительность",
      "Mobile Data": "Мобильные данные",
      "Wi-Fi · Performance": "Wi-Fi · Производительность",
      "Your connectivity companion": "Ваш помощник по подключению",
      "Forecast API connection": "Подключение к API прогнозирования",
      "Ask about connection quality, servers or settings":
          "Спросите о качестве подключения, серверах или настройках",
      "DEVICE DATA": "ДАННЫЕ УСТРОЙСТВА",
      "Preview": "Предпросмотр",
      "SUGGESTED QUESTIONS": "ПРЕДЛАГАЕМЫЕ ВОПРОСЫ",
      "You can also type your own question below.":
          "Вы также можете ввести свой вопрос ниже.",
      "View servers": "Посмотреть серверы",
      "Open diagnostics": "Открыть диагностику",
      "Run Diagnostics and review the measurements available on your device. Try another eligible endpoint only when its profile is configured, and compare results under similar network conditions.":
          "Запустите диагностику и просмотрите измерения, доступные на устройстве. Используйте другой подходящий узел только при настроенном профиле и сравнивайте результаты в схожих сетевых условиях.",
    },
    "kri": <String, String>{
      "Preparing DēGlitch…": "DēGlitch de prepare…",
      "DēGlitch could not finish starting": "DēGlitch nɔ able fɔ start finis",
      "Check the app setup and try again.": "Chɛk di app setup ɛn try again.",
      "Retry": "Try again",
      "Return to account check": "Go bak na akawnt chɛk",
      "This destination is not registered yet": "Dis ples nɔ register yet",
      "Sign out and restart": "Log out ɛn start again",
      "Sign in required after signing out.":
          "Yu fɔ log in bak afta yu log out.",
      "Change Password": "Chenj password",
      "Protect your account": "Protec yu akawnt",
      "Confirm your current password before choosing a new one. Passwords are case-sensitive.":
          "Confirm yu current password bifo yu chuz new wan. Password de different wit capital letter.",
      "Update password": "Chenj password",
      "Password strength": "Password strong",
      "Password changes are not available for this sign-in method.":
          "Dis sign-in way nɔ allow password change.",
      "Your password has been updated successfully.":
          "Yu password don update fine.",
      "Clear connection history?": "Klia kɔnɛkshɔn istori?",
      "Clear history": "Klia istori",
      "Connection History": "Kɔnɛkshɔn istori",
      "Recent sessions": "Session dɛn we jɔs apin",
      "Your connections at a glance": "See yu kɔnɛkshɔn dɛn quick",
      "Reset filters": "Reset filter dɛn",
      "SESSION DETAILS": "SESSION DITEL DƐN",
      "Close": "Klos",
      "Diagnostics": "Diagnostics",
      "Quick Access": "Quick access",
      "More": "Mɔ",
      "Your connectivity toolkit": "All yu kɔnɛkshɔn tul dɛn",
      "Manage tools, connection behavior and support.":
          "Manage tul dɛn, kɔnɛkshɔn way ɛn sɔpɔt.",
      "DēGlitch": "DēGlitch",
      "Detect. Adapt. Connect. · Release details in About DēGlitch.":
          "Fɛn am. Adapt. Kɔnɛkt. · Release info de na About DēGlitch.",
      "Soon": "E go kam soon",
      "Create notification": "Kreate nɔtifikeshɔn",
      "Publish an app announcement or send a personal account update.":
          "Publish app announcement ɔ sɛn personal akawnt update.",
      "All users": "All user dɛn",
      "One user": "Wan user",
      "General": "Jɛnɛral",
      "Maintenance": "Fiks-ɔp",
      "Security": "Sikuriti",
      "Account": "Akawnt",
      "Product update": "Nyu tin na di app",
      "Publish": "Pɔblish",
      "Notifications": "Nɔtifikeshɔn dɛn",
      "You": "Yu",
      "You're all caught up": "Yu don catch all nɔtifikeshɔn dɛn",
      "There are no notifications right now. Announcements and updates for your account will appear here.":
          "Nɔ nɔtifikeshɔn now. Announcement ɛn yu akawnt update go show ya.",
      "Some notification sources could not be refreshed. Your inbox is still available.":
          "Some nɔtifikeshɔn source nɔ able fɔ refresh, but yu inbox still de.",
      "Smarter Connectivity. Safer Tomorrow.":
          "Betah kɔnɛkshɔn. Mo sef tumara.",
      "Our purpose": "Wetin wi de try fɔ du",
      "Latest release notes": "Latest release note dɛn",
      "Release information could not be refreshed. Showing the app information available on this device.":
          "Wi nɔ able fɔ refresh release info. Wi de show di app info we de na dis divays.",
      "Core areas": "Main area dɛn",
      "Adaptive connectivity": "Adaptive kɔnɛkshɔn",
      "Recommendations based on available context and measurements.":
          "Recommendation dɛn based pan di context ɛn measurement we de.",
      "Network health and diagnostics": "Nɛtwɔk health ɛn diagnostics",
      "Connection indicators and guided troubleshooting.":
          "Kɔnɛkshɔn sign dɛn ɛn guide fɔ solve problem.",
      "Activity and network profiles": "Activity ɛn nɛtwɔk profayl dɛn",
      "Preference presets for different activities and environments.":
          "Preference setup fɔ different activity ɛn environment.",
      "Security and privacy controls": "Sikuriti ɛn prayvasi control dɛn",
      "User-facing controls designed around data minimization.":
          "Control dɛn we try fɔ collect less data.",
      "Intended platform scope": "Platform we plan fɔ sɔpɔt",
      "Platform availability depends on implementation and verification for each operating system.":
          "Platform availability depend pan how wi implement ɛn test am pan each operating system.",
      "Information and policies": "Information ɛn policy dɛn",
      "Privacy policy": "Prayvasi pɔlisi",
      "Terms of use": "Terms fɔ use",
      "Open-source licenses": "Open-source license dɛn",
      "DēGlitch project": "DēGlitch prɔjɛkt",
      "Built as a software engineering project":
          "Mek am as software engineering project",
      "© DēGlitch": "© DēGlitch",
      "Your account": "Yu akawnt",
      "Select your country": "Chuz yu kontri",
      "Your account information is stored securely in your DēGlitch profile.":
          "Yu akawnt info de sev sef na yu DēGlitch profayl.",
      "Choose your activity": "Chuz yu activity",
      "Each profile expresses different connection priorities. DēGlitch can use these preferences when its recommendation service is connected.":
          "Each profayl get different kɔnɛkshɔn priority. DēGlitch kin use dɛn when recommendation service kɔnɛkt.",
      "Measurement details": "Measurement detail dɛn",
      "Your preferences are saved to your account and guide advisory recommendations. They do not automatically switch VPN servers or start background monitoring.":
          "Yu preference dɛn de sev na yu akawnt ɛn guide recommendation. Dɛn nɔ go change VPN sɛva by demself ɔ start background monitoring.",
      "How can we help?": "Aw wi kin ɛlp yu?",
      "Find answers or get help with your connection.":
          "Find answer ɔ get ɛlp wit yu kɔnɛkshɔn.",
      "Tap to open": "Tap fɔ opin",
      "Language Settings": "Language sɛtin dɛn",
      "Choose Your Language": "Chuz yu language",
      "Select your preferred language. You can change this anytime.":
          "Chuz di language we yu like. Yu kin change am anytime.",
      "Save": "Sev",
      "Delete profile?": "Dilit profayl?",
      "Connection profiles": "Kɔnɛkshɔn profayl dɛn",
      "Save preference presets for different places and activities.":
          "Sev preference setup fɔ different place ɛn activity.",
      "Starter suggestions · saved to your DēGlitch account when available":
          "Starter suggestion dɛn · sev na yu DēGlitch akawnt when e possible",
      "Tap to select": "Tap fɔ chuz",
      "Set default": "Set as default",
      "Your privacy, your control": "Yu prayvasi, yu control",
      "Choose what DēGlitch should retain and review security controls available on your platform.":
          "Chuz wetin DēGlitch fɔ keep ɛn chɛk sikuriti control we de pan yu platform.",
      "Availability depends on operating-system APIs and the selected connectivity implementation. These controls do not enforce protection until connected to platform services.":
          "Availability depend pan operating system API ɛn di kɔnɛkshɔn implementation. Dis control dɛn nɔ go protect yu until dɛn kɔnɛkt wit platform service.",
      "Featured profile": "Profayl we wi pik",
      "Other Available Profiles": "Other profayl dɛn we de",
      "All Available Profiles": "All profayl dɛn we de",
      "Recently used profiles": "Profayl dɛn yu use recent",
      "No recent profiles yet": "No recent profayl yet",
      "Connect to a profile and DēGlitch will add it here automatically.":
          "Kɔnɛkt to wan profayl ɛn DēGlitch go add am ya by itself.",
      "Send message": "Sɛn mɛsej",
      "AI Assistance": "AI ɛlp",
      "Ask DēGlitch Assistant…": "Aks DēGlitch Assistant…",
      "Why is my connection slow?": "Wetin mek mi kɔnɛkshɔn slow?",
      "Recommend a server": "Recommend wan sɛva",
      "Explain my diagnostics": "Explain mi diagnostics",
      "How can I save data?": "Aw mi kin sev data?",
      "DēGlitch is a context-aware adaptive connectivity project designed to help users understand connection quality and choose appropriate connectivity settings based on available network conditions, device constraints and activity preferences.":
          "DēGlitch na project we de adapt kɔnɛkshɔn wit context. E de ɛlp user dɛn undastand kɔnɛkshɔn quality ɛn chuz kɔnɛkshɔn sɛtin based pan nɛtwɔk, divays ɛn activity.",
      "Delete": "Dilit",
      "Current password": "Di password naw",
      "Enter your current password.": "Put yu current password.",
      "New password": "Nyu password",
      "Confirm new password": "Kɔnfam nyu password",
      "Use at least 12 characters.": "Use at least 12 character.",
      "Include at least one uppercase letter.":
          "Put at least wan capital letter.",
      "Include at least one lowercase letter.":
          "Put at least wan small letter.",
      "Include at least one special character.":
          "Put at least wan special character.",
      "Choose a password different from your current one.":
          "Chuz password we different from yu current one.",
      "Start typing to check password strength":
          "Start type fɔ chɛk password strong",
      "Weak password": "Wik password",
      "Getting stronger": "E de strong more",
      "Strong password": "Trɔŋ password",
      "12+ characters": "12+ character",
      "Special character": "Spɛshal karakta",
      "Different from current": "Different from current one",
      "Passwords match": "Password dɛn match",
      "Unknown location": "Unknown place",
      "This connection is currently active.": "Dis kɔnɛkshɔn de active now.",
      "The session ended unexpectedly or its final status was not recorded.":
          "Di session don stop unexpected ɔ dɛn nɔ record di final status.",
      "Connection history cleared.": "Kɔnɛkshɔn istori don clear.",
      "Avg. measured health": "Average measured health",
      "Total time": "Ɔl di tɛm",
      "All time": "Ɔl tɛm",
      "7 days": "7 de",
      "30 days": "30 de",
      "No matching sessions": "No session match",
      "No connection history yet": "Kɔnɛkshɔn istori nɔ de yet",
      "Try another status or date range to see more sessions.":
          "Try another status ɔ date range fɔ see more session.",
      "Your saved connection sessions will appear here after you connect.":
          "Yu sev kɔnɛkshɔn session dɛn go show ya afta yu kɔnɛkt.",
      "Connection health": "Kɔnɛkshɔn health",
      "Not measured": "Nɔ measure",
      "Data received": "Data we receive",
      "Data sent": "Data we send",
      "Internet Connection": "Intanɛt kɔnɛkshɔn",
      "Packet Loss Test": "Packet loss test",
      "TCP Connection Time": "TCP kɔnɛkshɔn time",
      "Jitter Test": "Jitter test",
      "Server Load": "Sɛva load",
      "VPN Endpoint": "VPN endpoint",
      "Running Tests...": "Test dɛn de run…",
      "Tests Cancelled": "Test dɛn cancel",
      "Diagnostics Complete": "Diagnostics don complete",
      "This may take a few seconds": "Dis kin tek some second",
      "You can run the diagnostics again": "Yu kin run diagnostics again",
      "Run Again": "Run again",
      "Checking…": "E de chɛk…",
      "Checking tunnel status...": "E de chɛk tunnel status…",
      "Connected — internet verified": "Kɔnɛkt — intanɛt don verify",
      "Tunnel active — checking server response":
          "Tunnel active — e de chɛk sɛva response",
      "Auto-connect could not start. You can connect manually.":
          "Auto-connect nɔ start. Yu kin kɔnɛkt by yuself.",
      "Last handshake": "Las hanshɛk",
      "Tunnel active": "Tunnel de wok",
      "Server Recommendation": "Sɛva recommendation",
      "AI selects the best server for you": "AI chuz di best sɛva fɔ yu",
      "Run Diagnostics": "Run diagnostics",
      "Check your connection health": "Chɛk yu kɔnɛkshɔn health",
      "View Connection History": "See kɔnɛkshɔn istori",
      "See past connections": "See yu old kɔnɛkshɔn dɛn",
      "QUICK TOOLS": "QUICK TUL DƐN",
      "CONNECTION PREFERENCES": "KƆNƐKSHƆN PREFERENCE DƐN",
      "MORE OPTIONS": "MORE OPTION DƐN",
      "Check connection": "Chɛk kɔnɛkshɔn",
      "Find a better route": "Find betah route",
      "Past sessions": "Old session dɛn",
      "Auto-connect": "Kɔnɛkt otomatik",
      "Connect the last selected profile when DēGlitch opens":
          "Kɔnɛkt di last profayl we yu chuz when DēGlitch opin",
      "Lite Mode": "Lite Mod",
      "Reduce optional foreground polling and diagnostics checks":
          "Reduce optional foreground chɛk ɛn diagnostics",
      "Data Saver": "Data saver",
      "Reduce how often optional connection probes run":
          "Reduce how often optional kɔnɛkshɔn chɛk dɛn run",
      "Not available until per-app routing is implemented":
          "E nɔ de until per-app routing don implement",
      "Troubleshooting and FAQs": "Problem solving ɛn FAQ dɛn",
      "Version, app information and credits": "Version, app info ɛn credit dɛn",
      "Back": "Go bak",
      "New conversation": "Nyu tɔk",
      "Test API connection": "Test API kɔnɛkshɔn",
      "Audience": "Udat go si am",
      "Recipient Firebase UID": "Firebase UID fɔ di pɔsin",
      "Paste the recipient user UID": "Paste di recipient user UID",
      "Category": "Kayn",
      "Title": "Taytul",
      "Message": "Mɛsej",
      "Enable push notifications": "Enable push nɔtifikeshɔn dɛn",
      "About DēGlitch": "Bɔt DēGlitch",
      "Account Information": "Akawnt info",
      "Change password": "Chenj password",
      "Update your sign-in credentials": "Update yu sign-in detail dɛn",
      "Activity Preferences": "Activity preference dɛn",
      "Prefer low latency": "Mek latency smɔl fɔs",
      "Give response time higher weight": "Give response time more weight",
      "Prefer stability": "Mek i stebul fɔs",
      "Give consistency and low loss higher weight":
          "Give consistency ɛn low packet loss more weight",
      "Adaptive recommendations": "Adaptive recommendation dɛn",
      "Allow suggestions to reflect this profile":
          "Allow suggestion dɛn fɔ use dis profayl",
      "Background checks": "Background chɛk dɛn",
      "Permit non-essential periodic checks":
          "Allow periodic chɛk dɛn we nɔ essential",
      "Run diagnostics": "Rɔn diagnostics",
      "Contact support": "Kɔntakt sɔpɔt",
      "Search help articles": "Search ɛlp article dɛn",
      "No matching articles": "No matching article",
      "Try another phrase or choose a different category.":
          "Try another phrase ɔ chuz another category.",
      "Add profile": "Ad profayl",
      "Edit profile": "Chenj profayl",
      "Delete profile": "Dilit profayl",
      "Network Profiles": "Nɛtwɔk profayl dɛn",
      "Security & Privacy": "Sikuriti ɛn prayvasi",
      "Kill switch": "Kill switch",
      "Block traffic if the tunnel drops, where supported":
          "Block traffic if tunnel drop, if divays sɔpɔt am",
      "Secure DNS preference": "Sef DNS preference",
      "Prefer configured DNS protection when supported":
          "Prefer di DNS protection we don setup, if e sɔpɔt am",
      "Minimize diagnostic data": "Reduce diagnostics data",
      "Clear history after 30 days": "Clear istori afta 30 days",
      "Preference only until storage cleanup is integrated":
          "Na preference only until storage cleanup don integrate",
      "App permissions": "App permission dɛn",
      "Review permissions requested by your device":
          "Chɛk permission we yu divays ask for",
      "Privacy details": "Prayvasi detail dɛn",
      "What is collected and why": "Wetin dɛn de collect ɛn why",
      "Export my data": "Export mi data",
      "Prepare a copy of available locally stored data":
          "Prepare copy of data we sev na dis divays",
      "Save changes": "Sev change dɛn",
      "Email address": "Email adrɛs",
      "Country": "Kontri",
      "Subject": "Wetin i bɔt",
      "Enter a subject.": "Put subject.",
      "Please provide at least 10 characters.": "Put at least 10 character.",
      "Submit report": "Send ripɔt",
      "Send request": "Sɛn am",
      "Help & Support": "Ɛlp ɛn sɔpɔt",
      "Profile": "Profayl",
      "Home": "Os",
      "Servers": "Sɛva dɛn",
      "Recommend": "Rikɔmɛnd",
      "History": "Istori",
      "Sessions": "Session dɛn",
      "Duration": "Time",
      "Activity": "Wetin yu de du",
      "Health": "Wɛlbɔdi",
      "Started": "Start",
      "Activity profile": "Activity profayl",
      "Profile name": "Profayl nem",
      "Short description": "Shɔt diskripshɔn",
      "Network preference": "Nɛtwɔk preference",
      "Create profile": "Kreate profayl",
      "Use selected profile": "Use di profayl we yu chuz",
      "Report a problem": "Ripɔt problem",
      "Save preferences": "Sev preference dɛn",
      "Select your country / region": "Chuz yu kontri ɔ region",
      "No profiles yet": "No profayl yet",
      "Unable to check your session": "Wi nɔ able fɔ chɛk yu session",
      "Please check your connection and try again.":
          "Chɛk yu kɔnɛkshɔn ɛn try again.",
      "Checking your account role…": "E de chɛk yu akawnt role…",
      "We could not load your account role. Check your connection and try again.":
          "Wi nɔ able fɔ load yu akawnt role. Chɛk yu kɔnɛkshɔn ɛn try again.",
      "Account setup needs attention": "Yu akawnt setup need attention",
      "Role route not configured": "Role route nɔ setup yet",
      "Opening your DēGlitch workspace…": "E de opin yu DēGlitch workspace…",
      "Sign out": "Log out",
      "Gaming": "Gem",
      "Streaming": "Streaming",
      "Studying": "Study",
      "Working": "Wok",
      "Browsing": "Browse",
      "Video Call": "Video call",
      "Wi-Fi": "Wi-Fi",
      "Mobile data": "Fon data",
      "Any available": "Any one we de",
      "The passwords do not match.": "Di password dɛn nɔ match.",
      "Choose a stronger password.": "Chuz wan password we strong more.",
      "Please sign in again, then retry changing your password.":
          "Log in again, den try fɔ change yu password.",
      "Check your internet connection and try again.":
          "Chɛk yu intanɛt kɔnɛkshɔn ɛn try again.",
      "Could not update your password.": "Wi nɔ able fɔ update password.",
      "Enter a recipient UID.": "Put recipient UID.",
      "Enter a title.": "Put title.",
      "Enter a message.": "Put mɛsej.",
      "Enter your first name.": "Put yu first name.",
      "Enter your last name.": "Put yu last name.",
      "Please select your country.": "Chuz yu kontri.",
      "Please select your country / region.": "Chuz yu kontri ɔ region.",
      "Not recorded": "Nɔ record",
      "Address received successfully.": "Address don receive fine.",
      "DēGlitch profile": "DēGlitch profayl",
      "DēGlitch user": "DēGlitch yuza",
      "Just now": "Jɔs naw",
      "Account status": "Akawnt status",
      "Account type": "Kayn akawnt",
      "Email verified": "Email don verify",
      "Personal details": "Personal detail dɛn",
      "No email available": "No email de",
      "Loading your account information…": "E de load yu akawnt info…",
      "Your account profile is not available.": "Yu akawnt profayl nɔ de.",
      "Your account information has been saved.": "Yu akawnt info don sev.",
      "Phone number (optional)": "Fon nɔmba (if yu want)",
      "First name": "Fɔs nem",
      "Last name": "Las nem",
      "Account & connectivity": "Akawnt ɛn kɔnɛkshɔn",
      "Account & data": "Akawnt ɛn data",
      "Billing & plan": "Billing ɛn plan",
      "Bug report": "Ripɔt bug",
      "Getting started": "How fɔ start",
      "Frequently asked questions": "Question dɛn we people de ask often",
      "Quick support": "Kwik sɔpɔt",
      "Help article": "Ɛlp atikul",
      "Support request": "Aks fɔ ɛlp",
      "Your request has been submitted to DēGlitch support.":
          "Yu request don send go DēGlitch sɔpɔt.",
      "We could not submit your request. Check the support_tickets Firestore owner rule and try again.":
          "Wi nɔ able fɔ send request. Chɛk support_tickets Firestore owner rule ɛn try again.",
      "Your saved profiles are not syncing right now. The screen remains available on this device.":
          "Yu sev profayl dɛn nɔ de sync now. Dis screen still de pan dis divays.",
      "Starter profiles are saved locally. Enable the Firestore network_profiles owner rule to sync them.":
          "Starter profayl dɛn don sev na divays. Enable Firestore network_profiles owner rule fɔ sync dɛn.",
      "Profile saved on this device. Account sync requires the Firestore network_profiles owner rule.":
          "Profayl don sev na dis divays. Akawnt sync need Firestore network_profiles owner rule.",
      "Profile removal is local only until Firestore permissions are updated.":
          "Profayl removal go na local only until Firestore permission dɛn update.",
      "Default profile saved locally; Firestore sync needs updated owner rules.":
          "Default profayl don sev local. Firestore sync need updated owner rule dɛn.",
      "Profile selected. Account sync is unavailable until Firestore permissions are updated.":
          "Profayl don select. Akawnt sync nɔ de until Firestore permission dɛn update.",
      "Showing DēGlitch help articles while new published articles are unavailable.":
          "Wi de show DēGlitch ɛlp article dɛn while new article nɔ de.",
      "Showing the built-in help articles. Published support content could not be refreshed.":
          "Wi de show di ɛlp article dɛn we de inside. Wi nɔ able fɔ refresh published sɔpɔt content.",
      "Showing the last saved device preferences. Firestore sync is currently unavailable.":
          "Wi de show di last preference dɛn we sev na divays. Firestore sync nɔ de now.",
      "Showing your saved device preferences. Account sync is temporarily unavailable.":
          "Wi de show yu preference dɛn we sev na divays. Akawnt sync nɔ de for now.",
      "Activity preferences saved successfully.":
          "Activity preference dɛn don sev fine.",
      "Activity preference saved on this device. Account sync is unavailable until Firestore access is fixed.":
          "Activity preference don sev na dis divays. Akawnt sync go de when Firestore access don fix.",
      "Saved locally, but the connection test could not finish: ":
          "Don sev local, but kɔnɛkshɔn test nɔ finish: ",
      "Could not evaluate these priorities: ":
          "Wi nɔ able fɔ chɛk dɛn priority: ",
      "Connection history is saved on this device. Account sync is temporarily unavailable.":
          "Kɔnɛkshɔn istori don sev na dis divays. Akawnt sync nɔ de for now.",
      "Showing your saved sessions on this device. Account sync is temporarily unavailable.":
          "Wi de show session dɛn we sev na dis divays. Akawnt sync nɔ de for now.",
      "Showing sessions saved on this device. They are not yet available to your other devices.":
          "Wi de show session dɛn we sev na dis divays. Dɛn nɔ de pan yu oda divays yet.",
      "Some recent sessions are still saved only on this device.":
          "Some recent session dɛn still sev na dis divays only.",
      "Showing the last saved sessions on this device while account sync reconnects.":
          "Wi de show di last session dɛn we sev na divays while akawnt sync de reconnect.",
      "Push notifications are enabled on this device.":
          "Push nɔtifikeshɔn dɛn don enable pan dis divays.",
      "Push notifications could not be enabled: ":
          "Wi nɔ able fɔ enable push nɔtifikeshɔn dɛn: ",
      "Interrupted": "Don interrupt",
      "Active": "E de active",
      "Success": "I wok",
      "PERSONAL": "FƆ YU",
      "Create a profile to save your preferred activity and network settings.":
          "Kreate profayl fɔ sev yu activity ɛn nɛtwɔk sɛtin we yu like.",
      "Save profile": "Sev profayl",
      "Edit network profile": "Edit nɛtwɔk profayl",
      "Create network profile": "Kreate nɛtwɔk profayl",
      "Choose another default profile before deleting this one.":
          "Chuz another default profayl bifo yu delete dis one.",
      "Secure tunnel": "Sef tunnel",
      "Tunnel Active": "Tunnel active",
      "Sierra Leone": "Salone",
      "United States": "America",
      "United Kingdom": "UK",
      "South Africa": "Sawt Afrika",
      "South Korea": "Sawt Koria",
      "United Arab Emirates": "UAE",
      "Performance": "Aw i de wok",
      "Reliability": "Aw i trɔŋ",
      "Data efficient": "Sev data",
      "Stability": "Stebul",
      "Low latency": "Smɔl latency",
      "Low jitter": "Smɔl jitter",
      "High performance": "Wok fayn",
      "Bandwidth": "Bandwidth",
      "Reliable connection": "Reliable kɔnɛkshɔn",
      "Hide password": "Ayd password",
      "Show password": "Sho password",
      "State / Province / Region (Optional)":
          "State / Province / Region (optional)",
      "Unable to create authentication account.":
          "Wi nɔ able fɔ kreate authentication akawnt.",
      "Your current password is incorrect.": "Yu current password nɔ korekt.",
      "Both the TCP and HTTPS reachability probes failed.":
          "TCP ɛn HTTPS reachability test dɛn fail.",
      "Gateway packet loss is not measured by the current Android probe service.":
          "Di current Android probe service nɔ de measure gateway packet loss.",
      "Internet reachability verified by TCP/HTTPS probes.":
          "TCP/HTTPS probe dɛn don verify say intanɛt de.",
      "Jitter requires repeated gateway RTT samples; that measurement is not available yet.":
          "Jitter need plenty gateway RTT sample; dis measurement nɔ de yet.",
      "No active DēGlitch profile is recorded.":
          "No active DēGlitch profayl don record.",
      "No fresh, trusted server-load measurement is currently exposed to this app.":
          "Dis app nɔ get fresh ɛn trusted sɛva load measurement now.",
      "TCP connection to 1.1.1.1:443 could not be timed.":
          "Wi nɔ able fɔ measure TCP kɔnɛkshɔn time go 1.1.1.1:443.",
      "The Android VPN status service did not return a result.":
          "Android VPN status service nɔ return result.",
      "Preference saved on this device. Account sync is not available yet.":
          "Preference don sev na dis divays. Akawnt sync nɔ de yet.",
      "Preference saved to your account.": "Preference don sev na yu akawnt.",
      "Showing your saved device preferences. Cloud sync is temporarily unavailable.":
          "Wi de show preference dɛn we sev na divays. Cloud sync nɔ de for now.",
      "Split Tunneling is not available until Android per-app routing is implemented.":
          "Split tunneling nɔ go de until Android per-app routing don implement.",
      "Enter the recipient UID.": "Put recipient UID.",
      "Sign-in and security": "Sign-in ɛn sikuriti",
      "Balance throughput and stable playback.":
          "Balance throughput ɛn stable playback.",
      "Balanced · Data efficient": "Balance · Data efficient",
      "Bandwidth · Stability": "Bandwidth · Stebul",
      "Connection priorities": "Kɔnɛkshɔn priority dɛn",
      "Favor predictable connectivity while moving.":
          "Prefer kɔnɛkshɔn we predictable when yu de move.",
      "Favor reliable access to development tools.":
          "Prefer reliable access to development tul dɛn.",
      "Low latency · Low jitter": "Smɔl latency · Smɔl jitter",
      "Prefer consistent quality for meetings and calls.":
          "Prefer steady quality fɔ meeting ɛn call.",
      "Prioritize responsive connections for online play.":
          "Prefer quick response kɔnɛkshɔn fɔ online game.",
      "Showing your saved device preferences. Account sync will resume when Firestore owner access is available.":
          "Wi de show preference dɛn we sev na divays. Akawnt sync go continue when Firestore owner access de.",
      "Stability · Low packet loss": "Stebul · Smɔl packet loss",
      "Stable · Low latency": "Stebul · Smɔl latency",
      "Support learning platforms and research sessions.":
          "Sɔpɔt learning platform ɛn research session.",
      "Test connection priorities": "Test kɔnɛkshɔn priority dɛn",
      "Testing current priorities…": "E de test current priority dɛn…",
      "Use a balanced profile for everyday browsing.":
          "Use balance profayl fɔ everyday browse.",
      "Use priorities from a custom network profile.":
          "Use priority dɛn from custom nɛtwɔk profayl.",
      "Your saved network-profile priorities":
          "Yu sev nɛtwɔk profayl priority dɛn",
      "How do I change my activity profile?":
          "Aw mi kin change mi activity profayl?",
      "How do I connect?": "Aw mi kin kɔnɛkt?",
      "How is my data handled?": "Aw dɛn de handle mi data?",
      "Lite Mode is intended to reduce non-essential background work on constrained networks or devices. Its actual effect depends on which background tasks are enabled in the implementation.":
          "Lite Mode de try fɔ reduce background work we nɔ essential pan weak nɛtwɔk ɔ divays. Di effect depend pan di background task dɛn we enable.",
      "Open Home, import or select a supported local profile, then use the connection control. Follow any operating-system permission prompt. The status should reflect the underlying connection service.":
          "Opin Home, import ɔ chuz supported local profayl, den use kɔnɛkshɔn control. Follow permission prompt from operating system. Status suppose fɔ show di real kɔnɛkshɔn service.",
      "Open Profile & Settings or More, select Activity Preferences, choose an activity such as Gaming, Video Call, Streaming, Studying or Browsing, and save your preference.":
          "Opin Profayl & Sɛtin dɛn ɔ More, chuz Activity Preferences, chuz activity like Gaming, Video Call, Streaming, Study ɔ Browse, den sev yu preference.",
      "Open View Connection History to see the sessions recorded by the app. Session history is only available for periods and fields that have been saved by the configured history service.":
          "Opin View Kɔnɛkshɔn Istori fɔ see session dɛn we app record. Istori get only di time ɛn field dɛn we istori service don sev.",
      "Review Security & Privacy for available controls. The app should avoid storing secrets or unnecessary browsing content, and data retention depends on the storage features enabled.":
          "Chɛk di control dɛn we de na Sikuriti & Prayvasi. Di app suppose avoid sev secret ɔ browsing content we nɔ need. Data retention depend pan storage feature dɛn we enable.",
      "What does Lite Mode do?": "Wetin Lite Mode de do?",
      "Where can I review past connections?":
          "Usay mi kin chɛk old kɔnɛkshɔn dɛn?",
      "Your data": "Yu data",
      "Connection protection": "Kɔnɛkshɔn protection",
      "Data and diagnostics": "Data ɛn diagnostics",
      "Diagnostic data preference": "Diagnostics data preference",
      "History retention preference": "Aw lɔng fɔ kip istori",
      "Avoid collecting browsing content or unnecessary personal data":
          "Avoid collect browsing content ɔ personal data we nɔ need.",
      "Saved locally; account sync could not be completed.":
          "Don sev local; akawnt sync nɔ complete.",
      "Saved on this device. Account sync needs the Firestore security & privacy owner rule.":
          "Don sev na dis divays. Akawnt sync need Firestore sikuriti & prayvasi owner rule.",
      "Network profile created.": "Nɛtwɔk profayl don kreate.",
      "Network profile updated.": "Nɛtwɔk profayl don update.",
      "Saved on this device. Account sync is not available yet.":
          "Don sev na dis divays. Akawnt sync nɔ de yet.",
      "Saved profiles": "Profayl dɛn we sev",
      "Enter a profile name.": "Put profayl name.",
      "3G/4G/5G · Data efficient": "3G/4G/5G · Sev data",
      "Campus Wi-Fi · Reliability": "Campus Wi-Fi · Trɔŋ",
      "Low latency · High performance": "Smɔl latency · Wok fayn",
      "Mobile Data": "Mobile data",
      "Wi-Fi · Performance": "Wi-Fi · Wok fayn",
      "Your connectivity companion": "Yu kɔnɛkshɔn companion",
      "Forecast API connection": "Forecast API kɔnɛkshɔn",
      "Ask about connection quality, servers or settings":
          "Ask about kɔnɛkshɔn quality, sɛva ɔ sɛtin",
      "DEVICE DATA": "DATA FRƆM FON",
      "Preview": "Luk fɔs",
      "SUGGESTED QUESTIONS": "QUESTION DƐN WE SUGGEST",
      "You can also type your own question below.":
          "Yu kin type yu own question down ya.",
      "View servers": "See sɛva dɛn",
      "Open diagnostics": "Opin diagnostics",
      "Run Diagnostics and review the measurements available on your device. Try another eligible endpoint only when its profile is configured, and compare results under similar network conditions.":
          "Run Diagnostics ɛn chɛk di measurement dɛn we yu divays get. Try another endpoint only if yu don setup di profayl, ɛn compare result dɛn wit similar nɛtwɔk condition.",
    },
  };

  // Only fixed app copy and explicitly allowlisted UI enums/country labels are
  // eligible for external runtime translation. Names, emails, user-entered text,
  // server identifiers, notification titles/bodies, diagnostic measurements,
  // and arbitrary backend errors remain untouched.
  static const Set<String> _runtimeUiSources = <String>{
    'Gateway health & quality',
    'Gateway health',
    'Switch DēGlitch gateway?',
    'Keep current server',
    'Switch server',
    'Best-server Auto-connect requires a supported native DēGlitch client.',
    'Measure',
    'Measuring…',
    'Measuring & switching…',
    'Measuring gateways…',
    'Switching an active tunnel requires confirmation. Automatic ranking uses only fresh measurements collected outside a DēGlitch tunnel.',
    'Published gateway observations are temporarily unavailable.',
    'No matching published gateway record was returned.',
    'Auto-connect using activity preferences',
    'Switch to the best measured gateway',
    'Independent client UDP probes require a supported native DēGlitch app. Browser views show server-side health only.',
    'Gateway CPU, memory and interface rates are server-agent observations. RTT, P95 and UDP probe non-response are measured by this device. RTT variation is not formal RTP jitter; UDP non-response is not universal IP packet loss.',
    'ONLINE',
    'STALE / UNKNOWN',
    'OFFLINE',
    'CPU',
    'MEMORY',
    'RECENT HANDSHAKES',
    'GATEWAY RX',
    'GATEWAY TX',
    'AGENT',
    'MEDIAN RTT',
    'P95 RTT',
    'UDP NON-RESPONSE',
    'RTT VARIATION',
    'PROBE REPLIES',
    'Enough replies for comparison.',
    'Insufficient replies for server ranking.',
    'No fresh client-to-gateway probe window is available.',
    'All',
    'Today',
    'Disconnected from ',
    'Connection verified to ',
    'Connection failed: ',
    'Tunnel started for ',
    'Waiting for server response.',
    'Yesterday',
    'Successful',
    'Issues',
    'Issue',
    'Role',
    'Status',
    'Yes',
    'No',
    'Logout Alert',
    'Ok',
    'API connected',
    'API not connected',
    'API not checked',
    'Checking API...',
    'Contacting the local forecasting API...',
    'API reachable and both forecast models are loaded. The models remain experimental and are not approved for automatic VPN switching.',
    'The API responded, but it did not report ready with models loaded.',
    'Hi! I’m DēGlitch Assistant. I can help you understand connection issues, diagnostics, server choices and connectivity settings. What would you like help with?',
    'Hi! I’m DēGlitch Assistant. What would you like help with?',
    'Uppercase',
    'Lowercase',
    'Number',
    'Pending',
    'Inactive',
    'Disabled',
    'Suspended',
    'Verified',
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December',
    'Failed',
    'Cancelled',
    'Waiting',
    'Recent',
    'Secure DēGlitch connection profile',
    'Verified reference connection profile',
    'Baseline connectivity workload',
    'Latency-sensitive workload',
    'Stability and video-call workload',
    'Throughput workload',
    'Mixed-traffic workload',
    'Connecting...',
    'Checking tunnel status...',
    'Disconnected',
    'Connected',
    'Connected — internet verified',
    'Tunnel active — checking server response',
    'Checking the forecasting service...',
    'The cloud assistant is not configured for this screen. No prototype response was generated.',
    'The forecasting API is not ready. Check the API connection.',
    'Personal',
    'Free',
    'Basic',
    'Premium',
    'Pro',
    'Super administrator',
    'Administrator',
    'User',
    'China',
    'Sierra Leone',
    'United States',
    'United Kingdom',
    'Canada',
    'Australia',
    'Nigeria',
    'Ghana',
    'South Africa',
    'India',
    'France',
    'Germany',
    'Spain',
    'Russia',
    'Japan',
    'South Korea',
    'Brazil',
    'United Arab Emirates',
    'Kenya',
    'Liberia',
    'Singapore',
    'Other',
    'Video Call',
    'Development',
    'Travel',
    'Custom',
    "12+ characters",
    "30 days",
    "3G/4G/5G · Data efficient",
    "7 days",
    "ABOUT DĒGLITCH",
    "ACCOUNT INFORMATION",
    "ACTIVITY PREFERENCES",
    "AI ASSISTANT",
    "AI Assistance",
    "AI Assistant",
    "AI RECOMMENDED",
    "AI Recommended",
    "AI selects the best server for you",
    "AI-ASSISTED SERVER SUGGESTIONS FOR YOUR CONNECTION",
    "AI-assisted server suggestions for your connection",
    "ALL COMPLETED CHECKS HAVE RESULTS",
    "ALL SERVERS",
    "ARE YOU SURE YOU WANT TO LOG OUT OF DĒGLITCH?",
    "ASK DĒGLITCH",
    "AUTO-CONNECT",
    "About DēGlitch",
    "Account",
    "Account & connectivity",
    "Account & data",
    "Account Information",
    "Account setup needs attention",
    "Account status",
    "Account type",
    "Active",
    "Activity",
    "Activity Preferences",
    "Activity and network profiles",
    "Activity preference saved on this device. Account sync is unavailable until Firestore access is fixed.",
    "Activity preferences saved successfully.",
    "Activity profile",
    "Adaptive connectivity",
    "Adaptive recommendations",
    "Add profile",
    "Address received successfully.",
    "All Available Profiles",
    "All Servers",
    "All completed checks have results",
    "All time",
    "All users",
    "Allow suggestions to reflect this profile",
    "Any available",
    "App permissions",
    "Are you sure you want to log out of DēGlitch?",
    "Ask DēGlitch",
    "Ask DēGlitch Assistant…",
    "Ask about connection quality, servers or settings",
    "Audience",
    "Auto-connect",
    "Auto-connect could not start. You can connect manually.",
    "Availability depends on operating-system APIs and the selected connectivity implementation. These controls do not enforce protection until connected to platform services.",
    "Avg. measured health",
    "Avoid collecting browsing content or unnecessary personal data",
    "BEST CHOICE",
    "Back",
    "Background checks",
    "Balance throughput and stable playback.",
    "Balanced · Data efficient",
    "Bandwidth",
    "Bandwidth · Stability",
    "Best Choice",
    "Billing & plan",
    "Block traffic if the tunnel drops, where supported",
    "Both the TCP and HTTPS reachability probes failed.",
    "Browsing",
    "Bug report",
    "Built as a software engineering project",
    "CANCEL",
    "CHECK AVAILABLE SIGNALS AND APPLY SUPPORTED OPTIMISATIONS.",
    "CHECK YOUR CONNECTION HEALTH",
    "CHOOSE LANGUAGE",
    "CHOOSE WHICH APPS USE THE VPN",
    "CLEAR",
    "CLEAR HISTORY",
    "CLOSE",
    "CONNECT",
    "CONNECT AUTOMATICALLY WHEN ENABLED BY THE APP",
    "CONNECTED",
    "CONNECTED FOR",
    "CONNECTING",
    "CONNECTION ERROR",
    "CONNECTION HEALTH",
    "CONNECTION PREFERENCES",
    "CONNECTION STATUS",
    "Campus Wi-Fi · Reliability",
    "Cancel",
    "Category",
    "Change Password",
    "Change password",
    "Check available signals and apply supported optimisations.",
    "Check connection",
    "Check the app setup and try again.",
    "Check your connection health",
    "Check your internet connection and try again.",
    "Checking your account role…",
    "Checking…",
    "Choose Your Language",
    "Choose a password different from your current one.",
    "Choose a stronger password.",
    "Choose another default profile before deleting this one.",
    "Choose language",
    "Choose what DēGlitch should retain and review security controls available on your platform.",
    "Choose which apps use the VPN",
    "Choose your activity",
    "Clear",
    "Clear History",
    "Clear connection history?",
    "Clear history",
    "Clear history after 30 days",
    "Close",
    "Confirm new password",
    "Confirm your current password before choosing a new one. Passwords are case-sensitive.",
    "Connect",
    "Connect automatically when enabled by the app",
    "Connect the last selected profile when DēGlitch opens",
    "Connect to a profile and DēGlitch will add it here automatically.",
    "Connected for",
    "Connecting",
    "Connection Health",
    "Connection History",
    "Connection Preferences",
    "Connection Status",
    "Connection error",
    "Connection health",
    "Connection history cleared.",
    "Connection history is saved on this device. Account sync is temporarily unavailable.",
    "Connection indicators and guided troubleshooting.",
    "Connection priorities",
    "Connection profiles",
    "Connection protection",
    "Contact support",
    "Core areas",
    "Could not evaluate these priorities: ",
    "Could not update your password.",
    "Country",
    "Create a profile to save your preferred activity and network settings.",
    "Create network profile",
    "Create notification",
    "Create profile",
    "Current password",
    "DATA SAVER",
    "DEVICE DATA",
    "DIAGNOSTICS",
    "DIAGNOSTICS COMPLETE",
    "DISABLED",
    "DISCONNECT",
    "DISCONNECTED",
    "DNS",
    "Data Saver",
    "Data and diagnostics",
    "Data efficient",
    "Data received",
    "Data sent",
    "Default profile saved locally; Firestore sync needs updated owner rules.",
    "Delete",
    "Delete profile",
    "Delete profile?",
    "Detect. Adapt. Connect. · Release details in About DēGlitch.",
    "Diagnostic data preference",
    "Diagnostics",
    "Diagnostics Complete",
    "Different from current",
    "Disconnect",
    "Duration",
    "DĒGLITCH",
    "DēGlitch",
    "DēGlitch could not finish starting",
    "DēGlitch is a context-aware adaptive connectivity project designed to help users understand connection quality and choose appropriate connectivity settings based on available network conditions, device constraints and activity preferences.",
    "DēGlitch profile",
    "DēGlitch project",
    "DēGlitch user",
    "ENABLED",
    "Each profile expresses different connection priorities. DēGlitch can use these preferences when its recommendation service is connected.",
    "Edit network profile",
    "Edit profile",
    "Email address",
    "Email verified",
    "Enable push notifications",
    "Enabled",
    "Enter a message.",
    "Enter a profile name.",
    "Enter a recipient UID.",
    "Enter a subject.",
    "Enter a title.",
    "Enter the recipient UID.",
    "Enter your current password.",
    "Enter your first name.",
    "Enter your last name.",
    "Explain my diagnostics",
    "Export my data",
    "FAVORITES",
    "FIND A BETTER ROUTE",
    "Favor predictable connectivity while moving.",
    "Favor reliable access to development tools.",
    "Favorites",
    "Featured profile",
    "Find a better route",
    "Find answers or get help with your connection.",
    "First name",
    "Forecast API connection",
    "Frequently asked questions",
    "GAMING",
    "GET HELP UNDERSTANDING YOUR CONNECTION",
    "Gaming",
    "Gateway packet loss is not measured by the current Android probe service.",
    "General",
    "Get help understanding your connection",
    "Getting started",
    "Getting stronger",
    "Give consistency and low loss higher weight",
    "Give response time higher weight",
    "HEALTH SCORE",
    "HELP & SUPPORT",
    "HI! I CAN HELP EXPLAIN CONNECTION STATUS, DIAGNOSTICS, SERVER CHOICES, LITE MODE AND SUPPORTED SETTINGS.",
    "HIGH",
    "HISTORY",
    "HOME",
    "Health",
    "Health Score",
    "Help & Support",
    "Help article",
    "Hi! I can help explain connection status, diagnostics, server choices, Lite Mode and supported settings.",
    "Hide password",
    "High",
    "High performance",
    "History",
    "History retention preference",
    "Home",
    "How can I save data?",
    "How can we help?",
    "How do I change my activity profile?",
    "How do I connect?",
    "How is my data handled?",
    "I CAN EXPLAIN AVAILABLE MEASUREMENTS AND SUGGEST SUPPORTED CHECKS, BUT I CANNOT GUARANTEE A PARTICULAR SPEED INCREASE.",
    "I can explain available measurements and suggest supported checks, but I cannot guarantee a particular speed increase.",
    "IMPORT/SELECT THE LOCAL PROFILE",
    "INTERNET CONNECTION",
    "Import/select the local profile",
    "Include at least one lowercase letter.",
    "Include at least one special character.",
    "Include at least one uppercase letter.",
    "Information and policies",
    "Intended platform scope",
    "Internet Connection",
    "Internet reachability verified by TCP/HTTPS probes.",
    "Interrupted",
    "JITTER TEST",
    "Jitter Test",
    "Jitter requires repeated gateway RTT samples; that measurement is not available yet.",
    "Just now",
    "Kill switch",
    "LANGUAGE",
    "LANGUAGE PREFERENCE SAVED.",
    "LANGUAGE SWITCHING IS NOT CONNECTED TO THE APP YET. CONNECT THE LOCALE CONTROLLER IN THE APP ROOT.",
    "LAST HANDSHAKE",
    "LATENCY",
    "LATENCY TEST",
    "LIMIT OPTIONAL BACKGROUND DATA USE",
    "LITE MODE",
    "LIVE TUNNEL STATUS IS NOT CONNECTED TO DIAGNOSTICS.",
    "LOG OUT",
    "LOG OUT?",
    "LOWEST MEASURED LATENCY",
    "Language",
    "Language Settings",
    "Language preference saved.",
    "Language switching is not connected to the app yet. Connect the locale controller in the app root.",
    "Last handshake",
    "Last name",
    "Latency",
    "Latency Test",
    "Latest release notes",
    "Limit optional background data use",
    "Lite Mode",
    "Lite Mode is intended to reduce non-essential background work on constrained networks or devices. Its actual effect depends on which background tasks are enabled in the implementation.",
    "Live tunnel status is not connected to diagnostics.",
    "Loading your account information…",
    "Log Out",
    "Log out?",
    "Low jitter",
    "Low latency",
    "Low latency · High performance",
    "Low latency · Low jitter",
    "Lowest measured latency",
    "MANAGE SAVED CONNECTION PREFERENCES",
    "MANAGE TOOLS, CONNECTION BEHAVIOR AND SUPPORT.",
    "MORE",
    "MORE OPTIONS",
    "Maintenance",
    "Manage saved connection preferences",
    "Manage tools, connection behavior and support.",
    "Measurement details",
    "Message",
    "Minimize diagnostic data",
    "Mobile Data",
    "Mobile data",
    "More",
    "More Options",
    "NETWORK BOOST",
    "NETWORK BOOST STATUS",
    "NETWORK PROFILES",
    "NO DATA AVAILABLE",
    "NO SERVERS ARE AVAILABLE RIGHT NOW.",
    "NOTIFICATIONS",
    "Network Boost",
    "Network Boost status",
    "Network Profiles",
    "Network health and diagnostics",
    "Network preference",
    "Network profile created.",
    "Network profile updated.",
    "New conversation",
    "New password",
    "No active DēGlitch profile is recorded.",
    "No connection history yet",
    "No data available",
    "No email available",
    "No fresh, trusted server-load measurement is currently exposed to this app.",
    "No matching articles",
    "No matching sessions",
    "No profiles yet",
    "No recent profiles yet",
    "No servers are available right now.",
    "Not available until per-app routing is implemented",
    "Not measured",
    "Not recorded",
    "Notifications",
    "OTHER AVAILABLE SERVERS",
    "One user",
    "Open Home, import or select a supported local profile, then use the connection control. Follow any operating-system permission prompt. The status should reflect the underlying connection service.",
    "Open Profile & Settings or More, select Activity Preferences, choose an activity such as Gaming, Video Call, Streaming, Studying or Browsing, and save your preference.",
    "Open View Connection History to see the sessions recorded by the app. Session history is only available for periods and fields that have been saved by the configured history service.",
    "Open diagnostics",
    "Open-source licenses",
    "Opening your DēGlitch workspace…",
    "Other Available Profiles",
    "Other Available Servers",
    "Our purpose",
    "PACKET LOSS",
    "PACKET LOSS TEST",
    "PASSED",
    "PERMISSION DENIED",
    "PERSONAL",
    "PREMIUM",
    "PRIVACY CONTROLS",
    "PROFILE",
    "PROFILE & SETTINGS",
    "PROFILE IMPORTED",
    "PROTECTED",
    "Packet Loss",
    "Packet Loss Test",
    "Passed",
    "Password changes are not available for this sign-in method.",
    "Password strength",
    "Passwords match",
    "Past sessions",
    "Paste the recipient user UID",
    "Performance",
    "Permission denied",
    "Permit non-essential periodic checks",
    "Personal details",
    "Phone number (optional)",
    "Platform availability depends on implementation and verification for each operating system.",
    "Please check your connection and try again.",
    "Please provide at least 10 characters.",
    "Please select your country / region.",
    "Please select your country.",
    "Please sign in again, then retry changing your password.",
    "Prefer configured DNS protection when supported",
    "Prefer consistent quality for meetings and calls.",
    "Prefer low latency",
    "Prefer stability",
    "Preference only until storage cleanup is integrated",
    "Preference presets for different activities and environments.",
    "Preference saved on this device. Account sync is not available yet.",
    "Preference saved to your account.",
    "Prepare a copy of available locally stored data",
    "Preparing DēGlitch…",
    "Preview",
    "Prioritize responsive connections for online play.",
    "Privacy Controls",
    "Privacy details",
    "Privacy policy",
    "Product update",
    "Profile",
    "Profile & Settings",
    "Profile imported",
    "Profile name",
    "Profile removal is local only until Firestore permissions are updated.",
    "Profile saved on this device. Account sync requires the Firestore network_profiles owner rule.",
    "Profile selected. Account sync is unavailable until Firestore permissions are updated.",
    "Protect your account",
    "Protected",
    "Publish",
    "Publish an app announcement or send a personal account update.",
    "Push notifications are enabled on this device.",
    "Push notifications could not be enabled: ",
    "QUICK ACCESS",
    "QUICK TOOLS",
    "Quick Access",
    "Quick Tools",
    "Quick support",
    "RECEIVED",
    "RECOMMEND",
    "RECOMMENDED",
    "RECONNECT",
    "REDUCE NON-ESSENTIAL BACKGROUND ACTIVITY",
    "RESULTS DEPEND ON YOUR NETWORK, DEVICE, ENDPOINT AND SERVICE PROVIDER. NO FIXED SPEED INCREASE IS GUARANTEED.",
    "RETRY",
    "REVIEW PERMISSIONS AND DATA CONTROLS",
    "RUN AGAIN",
    "RUN DIAGNOSTICS",
    "Received",
    "Recent sessions",
    "Recently used profiles",
    "Recipient Firebase UID",
    "Recommend",
    "Recommend a server",
    "Recommendations based on available context and measurements.",
    "Recommended",
    "Reconnect",
    "Reduce how often optional connection probes run",
    "Reduce non-essential background activity",
    "Reduce optional foreground polling and diagnostics checks",
    "Release information could not be refreshed. Showing the app information available on this device.",
    "Reliability",
    "Reliable connection",
    "Report a problem",
    "Reset filters",
    "Results depend on your network, device, endpoint and service provider. No fixed speed increase is guaranteed.",
    "Retry",
    "Return to account check",
    "Review Security & Privacy for available controls. The app should avoid storing secrets or unnecessary browsing content, and data retention depends on the storage features enabled.",
    "Review permissions and data controls",
    "Review permissions requested by your device",
    "Role route not configured",
    "Run Again",
    "Run Diagnostics",
    "Run Diagnostics and review the measurements available on your device. Try another eligible endpoint only when its profile is configured, and compare results under similar network conditions.",
    "Run diagnostics",
    "Running Tests...",
    "SAVE",
    "SECURITY",
    "SECURITY & PRIVACY",
    "SEE PAST CONNECTIONS",
    "SEND",
    "SENT",
    "SERVER DETAILS",
    "SERVER LOAD",
    "SERVER RECOMMENDATION",
    "SERVER TELEMETRY IS NOT CONNECTED.",
    "SERVERS",
    "SESSION DETAILS",
    "SMARTER CONNECTIVITY. A BETTER WAY FORWARD.",
    "SOMETHING WENT WRONG. PLEASE TRY AGAIN.",
    "SOON",
    "SPEED",
    "SPLIT TUNNELING",
    "STABILITY",
    "STABLE",
    "STREAMING",
    "STUDYING",
    "SUGGESTED QUESTIONS",
    "Save",
    "Save changes",
    "Save preference presets for different places and activities.",
    "Save preferences",
    "Save profile",
    "Saved locally, but the connection test could not finish: ",
    "Saved locally; account sync could not be completed.",
    "Saved on this device. Account sync is not available yet.",
    "Saved on this device. Account sync needs the Firestore security & privacy owner rule.",
    "Saved profiles",
    "Search help articles",
    "Secure DNS preference",
    "Secure tunnel",
    "Security",
    "Security & Privacy",
    "Security and privacy controls",
    "See past connections",
    "Select your country",
    "Select your country / region",
    "Select your preferred language. You can change this anytime.",
    "Send",
    "Send message",
    "Send request",
    "Sent",
    "Server Details",
    "Server Load",
    "Server Recommendation",
    "Server telemetry is not connected.",
    "Servers",
    "Sessions",
    "Set default",
    "Short description",
    "Show password",
    "Showing DēGlitch help articles while new published articles are unavailable.",
    "Showing sessions saved on this device. They are not yet available to your other devices.",
    "Showing the built-in help articles. Published support content could not be refreshed.",
    "Showing the last saved device preferences. Firestore sync is currently unavailable.",
    "Showing the last saved sessions on this device while account sync reconnects.",
    "Showing your saved device preferences. Account sync is temporarily unavailable.",
    "Showing your saved device preferences. Account sync will resume when Firestore owner access is available.",
    "Showing your saved device preferences. Cloud sync is temporarily unavailable.",
    "Showing your saved sessions on this device. Account sync is temporarily unavailable.",
    "Sign in required after signing out.",
    "Sign out",
    "Sign out and restart",
    "Sign-in and security",
    "Smarter Connectivity. A Better Way Forward.",
    "Smarter Connectivity. Safer Tomorrow.",
    "Some notification sources could not be refreshed. Your inbox is still available.",
    "Some recent sessions are still saved only on this device.",
    "Something went wrong. Please try again.",
    "Soon",
    "Special character",
    "Speed",
    "Split Tunneling",
    "Split Tunneling is not available until Android per-app routing is implemented.",
    "Stability",
    "Stability · Low packet loss",
    "Stable",
    "Stable · Low latency",
    "Start typing to check password strength",
    "Started",
    "Starter profiles are saved locally. Enable the Firestore network_profiles owner rule to sync them.",
    "Starter suggestions · saved to your DēGlitch account when available",
    "State / Province / Region (Optional)",
    "Streaming",
    "Strong password",
    "Studying",
    "Subject",
    "Submit report",
    "Success",
    "Support learning platforms and research sessions.",
    "Support request",
    "TCP Connection Time",
    "TCP connection to 1.1.1.1:443 could not be timed.",
    "THE ASSISTANT SERVICE IS NOT CONNECTED YET. YOU CAN STILL USE THE AVAILABLE APP SETTINGS.",
    "THE SELECTED LANGUAGE APPLIES THROUGHOUT THE APP AND IS REMEMBERED ON THIS DEVICE.",
    "Tap to open",
    "Tap to select",
    "Terms of use",
    "Test API connection",
    "Test connection priorities",
    "Testing current priorities…",
    "Tests Cancelled",
    "The Android VPN status service did not return a result.",
    "The assistant service is not connected yet. You can still use the available app settings.",
    "The passwords do not match.",
    "The selected language applies throughout the app and is remembered on this device.",
    "The session ended unexpectedly or its final status was not recorded.",
    "There are no notifications right now. Announcements and updates for your account will appear here.",
    "This connection is currently active.",
    "This destination is not registered yet",
    "This may take a few seconds",
    "Title",
    "Total time",
    "Troubleshooting and FAQs",
    "Try another phrase or choose a different category.",
    "Try another status or date range to see more sessions.",
    "Tunnel Active",
    "Tunnel active",
    "UNAVAILABLE",
    "Unable to check your session",
    "Unable to create authentication account.",
    "Unavailable",
    "Unknown location",
    "Update password",
    "Update your sign-in credentials",
    "Use a balanced profile for everyday browsing.",
    "Use at least 12 characters.",
    "Use priorities from a custom network profile.",
    "Use selected profile",
    "User-facing controls designed around data minimization.",
    "VIEW CONNECTION HISTORY",
    "VPN ENDPOINT",
    "VPN Endpoint",
    "Version, app information and credits",
    "View Connection History",
    "View servers",
    "WORKING",
    "We could not load your account role. Check your connection and try again.",
    "We could not submit your request. Check the support_tickets Firestore owner rule and try again.",
    "Weak password",
    "What does Lite Mode do?",
    "What is collected and why",
    "Where can I review past connections?",
    "Why is my connection slow?",
    "Wi-Fi",
    "Wi-Fi · Performance",
    "Working",
    "YOUR CONNECTIVITY TOOLKIT",
    "You",
    "You can also type your own question below.",
    "You can run the diagnostics again",
    "You're all caught up",
    "Your account",
    "Your account information has been saved.",
    "Your account information is stored securely in your DēGlitch profile.",
    "Your account profile is not available.",
    "Your connections at a glance",
    "Your connectivity companion",
    "Your connectivity toolkit",
    "Your current password is incorrect.",
    "Your data",
    "Your password has been updated successfully.",
    "Your preferences are saved to your account and guide advisory recommendations. They do not automatically switch VPN servers or start background monitoring.",
    "Your privacy, your control",
    "Your request has been submitted to DēGlitch support.",
    "Your saved connection sessions will appear here after you connect.",
    "Your saved network-profile priorities",
    "Your saved profiles are not syncing right now. The screen remains available on this device.",
    "es",
    "fr",
    "kri",
    "ru",
    "zh",
    "© DēGlitch",
    'University',
    'Roaming · Stability',
    'DEFAULT',
    'Unable to sync saved network profiles. Showing the profiles saved on this device.',
    'Could not save this profile. Check the profile details and try again.',
    'Default profile updated.',
    'Selected profile applied to your activity preferences.',
    'Could not apply this profile. Please try again.',
    'Unable to sync security preferences. Showing the settings saved on this device.',
    'Could not save this security preference. Please try again.',
    'Preference saved.',
    'Connection',
    'Features',
    'Feedback',
    'Submitting…',
    'We could not submit your request. Please check your connection and try again.',
    'We could not submit your request. Check the signed-in account and the Firestore support_tickets owner rule.',
    'App permissions is ready to connect to the app service.',
    'Privacy details is ready to connect to the app service.',
    'Export my data is ready to connect to the app service.',
  };

  static String translate(BuildContext context, String source) {
    // Every widget that asks for translated text subscribes to the runtime
    // translation notifier. Newly fetched strings and restored cache entries
    // therefore repaint the affected UI without rebuilding/replacing the router.
    context.dependOnInheritedWidgetOfExactType<DgTranslationScope>();
    final locale = Localizations.localeOf(context);
    final targetLanguage = locale.languageCode == 'zh'
        ? 'zh-Hans'
        : locale.languageCode;
    if (targetLanguage == 'en' || source.trim().isEmpty) return source;

    // 1. Translations shipped with the app: instant, and they work offline.
    final fallback = _fallbackTranslate(context, source);
    if (fallback != source ||
        _hasBundledTranslation(locale.languageCode, source)) {
      return fallback;
    }

    // 2. Remaining fixed app copy: translated online once, then cached.
    if (_runtimeUiSources.contains(source) ||
        DgUiCatalogue.isOnlineSource(source)) {
      return TranslationRuntime.instance.translateOrQueue(
        source: source,
        targetLanguage: targetLanguage,
        fallback: source,
      );
    }

    // 3. Messages with changing parts. Only the English pattern is sent, never
    // the server name, email or error detail it was filled with.
    final match = DgUiCatalogue.matchOnline(source);
    if (match != null) {
      final pattern = TranslationRuntime.instance.translateOrQueue(
        source: match.template,
        targetLanguage: targetLanguage,
        fallback: match.template,
      );
      if (pattern != match.template) {
        return match.fill(pattern, (value) => translate(context, value)) ??
            source;
      }
    }

    // 4. Names, emails, chat messages and other user content stay as written.
    return source;
  }

  /// Translates [text] only when it is exactly a sentence written by the app.
  /// Used in chat bubbles, where everything else belongs to the user or the AI.
  static String known(BuildContext context, String text) {
    final language = Localizations.localeOf(context).languageCode;
    final isAppText =
        _hasBundledTranslation(language, text) ||
        _runtimeUiSources.contains(text) ||
        DgUiCatalogue.isOnlineSource(text);
    return isAppText ? translate(context, text) : text;
  }

  static bool _hasBundledTranslation(String language, String source) =>
      _extra[language]?.containsKey(source) == true ||
      _extraKeyIgnoringCase(source) != null ||
      DgUiCatalogue.isBundled(source);

  static final Map<String, String> _extraKeys = <String, String>{
    for (final key in _extra['zh']!.keys) _looseKey(key): key,
  };

  static String _looseKey(String value) =>
      value.toLowerCase().replaceAll('...', '…');

  /// Finds `Connection History` for `Connection history`. An all-capitals key
  /// is only used for all-capitals text, so labels never start shouting.
  static String? _extraKeyIgnoringCase(String source) {
    final key = _extraKeys[_looseKey(source)];
    if (key == null) return null;
    final isCapitals = source == source.toUpperCase();
    return key == key.toUpperCase() && !isCapitals ? null : key;
  }

  static final RegExp _assistantLine = RegExp(
    r'^(\s*(?:[•*\-–]\s+|\d+[.)]\s+|#+\s+)?)([\s\S]*?)(\s*)$',
  );
  static final RegExp _figures = RegExp(
    r'(?:[0-9A-Fa-f]{0,4}:){2,}[0-9A-Fa-f]{0,4}|\d+(?:[.,:/]\d+)*',
  );

  /// Shows an assistant answer in the app language, line by line.
  ///
  /// Known report lines use the shipped translations. Other lines go to the
  /// DēGlitch translation API with every number and IP address replaced by a
  /// placeholder, and are kept in memory only, never saved on the device.
  static String assistantAnswer(BuildContext context, String answer) {
    if (Localizations.localeOf(context).languageCode == 'en') return answer;
    context.dependOnInheritedWidgetOfExactType<DgTranslationScope>();
    return answer
        .split('\n')
        .map((line) {
          final parts = _assistantLine.firstMatch(line);
          if (parts == null) return line;
          final body = _translateAssistantLine(context, parts.group(2)!);
          return '${parts.group(1)}$body${parts.group(3)}';
        })
        .join('\n');
  }

  static String _translateAssistantLine(BuildContext context, String line) {
    if (!RegExp(r'[A-Za-z]{2}').hasMatch(line)) return line;
    if (DgUiCatalogue.clearlyMatches(line)) {
      return _fallbackTranslate(context, line);
    }

    final values = <int, String>{};
    final masked = line.replaceAllMapped(_figures, (match) {
      final index = values.length;
      values[index] = match.group(0)!;
      return '{$index}';
    });
    final locale = Localizations.localeOf(context);
    final translated = TranslationRuntime.instance.translateOrQueue(
      source: masked,
      targetLanguage: locale.languageCode == 'zh'
          ? 'zh-Hans'
          : locale.languageCode,
      fallback: masked,
      saveOnDevice: false,
    );
    return DgTemplateMatch(masked, values).fill(translated, (v) => v) ?? line;
  }

  static const List<String> _simplifiedChineseFonts = <String>[
    'Microsoft YaHei UI',
    'Microsoft YaHei',
    'PingFang SC',
    'Noto Sans SC',
    'Noto Sans CJK SC',
  ];

  /// Fonts for characters the design font lacks. Without this the system may
  /// mix Traditional and Simplified Chinese fonts from one label to the next.
  static List<String>? fontFallback(Locale locale) =>
      locale.languageCode == 'zh' ? _simplifiedChineseFonts : null;

  static TextStyle? styleFor(BuildContext context, TextStyle? style) {
    final fonts = fontFallback(Localizations.localeOf(context));
    if (fonts == null) return style;
    return (style ?? const TextStyle()).copyWith(
      fontFamilyFallback: <String>[...fonts, ...?style?.fontFamilyFallback],
    );
  }

  /// Returns a localized relative-day label or a localized calendar date.
  /// Month names go through the same provider path, including Grok for Krio,
  /// rather than relying on platform locale data that may not support Krio.
  static String dateLabel(BuildContext context, DateTime value) {
    final date = value.toLocal();
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final day = DateTime(date.year, date.month, date.day);
    if (day == today) return translate(context, 'Today');
    if (day == today.subtract(const Duration(days: 1))) {
      return translate(context, 'Yesterday');
    }

    const months = <String>[
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July',
      'August',
      'September',
      'October',
      'November',
      'December',
    ];
    final locale = Localizations.localeOf(context).languageCode;
    if (locale == 'zh') return '${date.year}年${date.month}月${date.day}日';
    final month = translate(context, months[date.month - 1]);
    return switch (locale) {
      'ru' => '${date.day} $month ${date.year} г.',
      'es' || 'fr' || 'kri' => '${date.day} $month ${date.year}',
      _ => '$month ${date.day}, ${date.year}',
    };
  }

  /// Uses a 24-hour clock so AM/PM labels do not remain English in other locales.
  static String clockLabel(BuildContext context, DateTime value) {
    final date = value.toLocal();
    return MaterialLocalizations.of(context).formatTimeOfDay(
      TimeOfDay.fromDateTime(date),
      alwaysUse24HourFormat: true,
    );
  }

  /// Localizes compact elapsed-time units used by connection status displays.
  static String relativeTime(BuildContext context, Duration age) {
    final locale = Localizations.localeOf(context).languageCode;
    final amount = age.inSeconds < 60
        ? age.inSeconds.clamp(1, 59)
        : age.inMinutes < 60
        ? age.inMinutes
        : age.inHours < 24
        ? age.inHours
        : age.inDays;
    final unit = age.inSeconds < 60
        ? 'second'
        : age.inMinutes < 60
        ? 'minute'
        : age.inHours < 24
        ? 'hour'
        : 'day';

    return switch (locale) {
      'zh' => switch (unit) {
        'second' => '$amount秒前',
        'minute' => '$amount分钟前',
        'hour' => '$amount小时前',
        _ => '$amount天前',
      },
      'es' => switch (unit) {
        'second' => 'hace $amount s',
        'minute' => 'hace $amount min',
        'hour' => 'hace $amount h',
        _ => 'hace $amount d',
      },
      'fr' => switch (unit) {
        'second' => 'il y a $amount s',
        'minute' => 'il y a $amount min',
        'hour' => 'il y a $amount h',
        _ => 'il y a $amount j',
      },
      'ru' => switch (unit) {
        'second' => '$amount с назад',
        'minute' => '$amount мин назад',
        'hour' => '$amount ч назад',
        _ => '$amount дн. назад',
      },
      'kri' => switch (unit) {
        'second' => '$amount sekɔnd don pas',
        'minute' => '$amount minit don pas',
        'hour' => '$amount hɔɔ don pas',
        _ => '$amount day don pas',
      },
      _ => switch (unit) {
        'second' => '${amount}s ago',
        'minute' => '${amount}m ago',
        'hour' => '${amount}h ago',
        _ => '${amount}d ago',
      },
    };
  }

  /// Formats VPN session durations using the active app language.
  static String formatDuration(BuildContext context, Duration duration) {
    final locale = Localizations.localeOf(context).languageCode;
    final days = duration.inDays;
    final hours = duration.inHours % 24;
    final minutes = duration.inMinutes % 60;
    final seconds = duration.inSeconds;

    final dayUnit = switch (locale) {
      'zh' => '天',
      'fr' => 'j',
      'es' => 'd',
      'ru' => 'д',
      'kri' => ' day',
      _ => 'd',
    };
    final hourUnit = switch (locale) {
      'zh' => '小时',
      'fr' => 'h',
      'es' => 'h',
      'ru' => 'ч',
      'kri' => ' hr',
      _ => 'h',
    };
    final minuteUnit = switch (locale) {
      'zh' => '分钟',
      'fr' => 'min',
      'es' => 'min',
      'ru' => 'мин',
      'kri' => ' min',
      _ => 'm',
    };
    final secondUnit = switch (locale) {
      'zh' => '秒',
      'fr' => 's',
      'es' => 's',
      'ru' => 'с',
      'kri' => ' sec',
      _ => 's',
    };

    if (days > 0) return '$days$dayUnit $hours$hourUnit';
    if (duration.inHours > 0)
      return '${duration.inHours}$hourUnit ${minutes}$minuteUnit';
    if (duration.inMinutes > 0) return '${duration.inMinutes}$minuteUnit';
    return '$seconds$secondUnit';
  }

  /// Avoids sending interpolated counts as free-form text to the translation API.
  static String diagnosticsProgress(
    BuildContext context,
    int completed,
    int total,
  ) {
    final locale = Localizations.localeOf(context).languageCode;
    return switch (locale) {
      'zh' => '$total 项检查均有结果',
      'es' => '$completed de $total comprobaciones tienen resultados',
      'fr' => '$completed contrôles sur $total ont un résultat',
      'ru' => '$completed из $total проверок имеют результаты',
      'kri' => '$completed na $total check dem get result',
      _ => '$completed of $total checks have results',
    };
  }

  /// Translates only recognized account-plan values; unknown custom values remain unchanged.
  static String accountTypeLabel(BuildContext context, String value) {
    final key = switch (value.trim().toLowerCase()) {
      'free' => 'Free',
      'basic' => 'Basic',
      'premium' => 'Premium',
      'pro' => 'Pro',
      _ => null,
    };
    if (key == null) return value;
    return translate(context, key).toUpperCase();
  }

  /// Translates known Firebase role labels without modifying custom roles.
  static String accountRoleLabel(BuildContext context, String value) {
    final key = switch (value.trim().toLowerCase()) {
      'super' || 'super_admin' || 'superadmin' => 'Super administrator',
      'admin' || 'administrator' => 'Administrator',
      'user' || 'member' => 'User',
      _ => null,
    };
    return key == null ? value : translate(context, key);
  }

  /// Translates known account status enums while leaving custom status text intact.
  static String accountStatusLabel(BuildContext context, String value) {
    final key = switch (value.trim().toLowerCase()) {
      'active' => 'Active',
      'inactive' => 'Inactive',
      'pending' => 'Pending',
      'disabled' => 'Disabled',
      'suspended' => 'Suspended',
      'verified' => 'Verified',
      _ => null,
    };
    return key == null ? value : translate(context, key);
  }

  static String _fallbackTranslate(BuildContext context, String source) {
    final locale = Localizations.localeOf(context).languageCode;
    final l = Localizations.of<AppLocalizations>(context, AppLocalizations);

    final fromArb = l == null
        ? null
        : switch (source) {
            "DēGlitch" => l.appTitle,
            "Home" => l.home,
            "Servers" => l.servers,
            "Diagnostics" => l.diagnostics,
            "Profile" => l.profile,
            "More" => l.more,
            "Connected" => l.connected,
            "Disconnected" => l.disconnected,
            "Connecting" => l.connecting,
            "Connection error" => l.connectionError,
            "Received" => l.received,
            "Sent" => l.sent,
            "Last handshake" => l.lastHandshake,
            "Quick Access" => l.quickAccess,
            "Server Recommendation" => l.serverRecommendation,
            "AI-assisted server suggestions for your connection" =>
              l.serverRecommendationDescription,
            "Run Diagnostics" => l.runDiagnostics,
            "Check your connection health" => l.diagnosticsDescription,
            "View Connection History" => l.viewConnectionHistory,
            "See past connections" => l.pastConnections,
            "Profile & Settings" => l.profileAndSettings,
            "Account Information" => l.accountInformation,
            "Language" => l.language,
            "Activity Preferences" => l.activityPreferences,
            "Network Profiles" => l.networkProfiles,
            "Security & Privacy" => l.securityAndPrivacy,
            "Help & Support" => l.helpAndSupport,
            "About DēGlitch" => l.aboutDeGlitch,
            "Log Out" => l.logOut,
            "Log out?" => l.logOutQuestion,
            "Are you sure you want to log out of DēGlitch?" => l.logoutPrompt,
            "Cancel" => l.cancel,
            "Choose language" => l.chooseLanguage,
            "Language preference saved." => l.languageSaved,
            "Language switching is not connected to the app yet. Connect the locale controller in the app root." =>
              l.languageChangeNotConfigured,
            "Premium" => l.premium,
            "Your connectivity toolkit" => l.yourConnectivityToolkit,
            "Manage tools, connection behavior and support." =>
              l.manageToolsDescription,
            "Quick Tools" => l.quickTools,
            "Recommend" => l.recommend,
            "Find a better route" => l.findBetterRoute,
            "History" => l.history,
            "Connection Preferences" => l.connectionPreferences,
            "Auto-connect" => l.autoConnect,
            "Connect automatically when enabled by the app" =>
              l.autoConnectDescription,
            "Lite Mode" => l.liteMode,
            "Reduce non-essential background activity" => l.liteModeDescription,
            "Data Saver" => l.dataSaver,
            "Limit optional background data use" => l.dataSaverDescription,
            "More Options" => l.moreOptions,
            "Manage saved connection preferences" =>
              l.manageSavedConnectionPreferences,
            "Split Tunneling" => l.splitTunneling,
            "Choose which apps use the VPN" => l.splitTunnelingDescription,
            "Soon" => l.soon,
            "Review permissions and data controls" =>
              l.reviewPermissionsAndDataControls,
            "AI Assistant" => l.aiAssistant,
            "Get help understanding your connection" =>
              l.aiAssistantDescription,
            "Network Boost" => l.networkBoost,
            "Check available signals and apply supported optimisations." =>
              l.networkBoostDescription,
            "Results depend on your network, device, endpoint and service provider. No fixed speed increase is guaranteed." =>
              l.networkBoostDisclaimer,
            "Ask DēGlitch" => l.askAssistant,
            "Send" => l.send,
            "Hi! I can help explain connection status, diagnostics, server choices, Lite Mode and supported settings." =>
              l.assistantGreeting,
            "The assistant service is not connected yet. You can still use the available app settings." =>
              l.assistantUnavailable,
            "Connection Status" => l.connectionStatus,
            "Connected for" => l.connectedFor,
            "Connection Health" => l.connectionHealth,
            "Speed" => l.speed,
            "Stability" => l.stability,
            "Security" => l.security,
            "High" => l.high,
            "Stable" => l.stable,
            "Protected" => l.protected,
            "AI Recommended" => l.aiRecommended,
            "All Servers" => l.allServers,
            "Favorites" => l.favorites,
            "Recommended" => l.recommended,
            "Lowest measured latency" => l.lowestMeasuredLatency,
            "Latency" => l.latency,
            "Packet Loss" => l.packetLoss,
            "Health Score" => l.healthScore,
            "Other Available Servers" => l.otherAvailableServers,
            "Best Choice" => l.bestChoice,
            "Diagnostics Complete" => l.diagnosticsComplete,
            "All completed checks have results" => l.checksHaveResults,
            "Internet Connection" => l.internetConnection,
            "DNS" => l.dns,
            "Packet Loss Test" => l.packetLossTest,
            "Latency Test" => l.latencyTest,
            "Jitter Test" => l.jitterTest,
            "Server Load" => l.serverLoad,
            "VPN Endpoint" => l.vpnEndpoint,
            "Unavailable" => l.unavailable,
            "Passed" => l.passed,
            "Run Again" => l.runAgain,
            "Server telemetry is not connected." =>
              l.serverTelemetryUnavailable,
            "Live tunnel status is not connected to diagnostics." =>
              l.tunnelStatusUnavailable,
            "Enabled" => l.enabled,
            "Disabled" => l.disabled,
            "I can explain available measurements and suggest supported checks, but I cannot guarantee a particular speed increase." =>
              l.aiResponseDisclaimer,
            "Network Boost status" => l.networkBoostStatus,
            "No data available" => l.noData,
            "Clear History" => l.clearHistory,
            "Clear" => l.clear,
            "Save" => l.save,
            "Close" => l.close,
            "Permission denied" => l.permissionDenied,
            "Retry" => l.retry,
            "Something went wrong. Please try again." => l.errorTryAgain,
            "No servers are available right now." => l.noServers,
            "Profile imported" => l.profileImported,
            "Import/select the local profile" => l.importSelectProfile,
            "Gaming" => l.activityGaming,
            "Streaming" => l.activityStreaming,
            "Studying" => l.activityStudy,
            "Working" => l.activityWork,
            "Privacy Controls" => l.privacyControls,
            "Notifications" => l.notifications,
            "The selected language applies throughout the app and is remembered on this device." =>
              l.languageRestartNote,
            "Smarter Connectivity. A Better Way Forward." => l.aboutTagline,
            "Server Details" => l.serverDetails,
            "Reconnect" => l.reconnect,
            "Disconnect" => l.disconnect,
            "Connect" => l.connect,
            "DĒGLITCH" => l.appTitle.toUpperCase(),
            "HOME" => l.home.toUpperCase(),
            "SERVERS" => l.servers.toUpperCase(),
            "DIAGNOSTICS" => l.diagnostics.toUpperCase(),
            "PROFILE" => l.profile.toUpperCase(),
            "MORE" => l.more.toUpperCase(),
            "CONNECTED" => l.connected.toUpperCase(),
            "DISCONNECTED" => l.disconnected.toUpperCase(),
            "CONNECTING" => l.connecting.toUpperCase(),
            "CONNECTION ERROR" => l.connectionError.toUpperCase(),
            "RECEIVED" => l.received.toUpperCase(),
            "SENT" => l.sent.toUpperCase(),
            "LAST HANDSHAKE" => l.lastHandshake.toUpperCase(),
            "QUICK ACCESS" => l.quickAccess.toUpperCase(),
            "SERVER RECOMMENDATION" => l.serverRecommendation.toUpperCase(),
            "AI-ASSISTED SERVER SUGGESTIONS FOR YOUR CONNECTION" =>
              l.serverRecommendationDescription.toUpperCase(),
            "RUN DIAGNOSTICS" => l.runDiagnostics.toUpperCase(),
            "CHECK YOUR CONNECTION HEALTH" =>
              l.diagnosticsDescription.toUpperCase(),
            "VIEW CONNECTION HISTORY" => l.viewConnectionHistory.toUpperCase(),
            "SEE PAST CONNECTIONS" => l.pastConnections.toUpperCase(),
            "PROFILE & SETTINGS" => l.profileAndSettings.toUpperCase(),
            "ACCOUNT INFORMATION" => l.accountInformation.toUpperCase(),
            "LANGUAGE" => l.language.toUpperCase(),
            "ACTIVITY PREFERENCES" => l.activityPreferences.toUpperCase(),
            "NETWORK PROFILES" => l.networkProfiles.toUpperCase(),
            "SECURITY & PRIVACY" => l.securityAndPrivacy.toUpperCase(),
            "HELP & SUPPORT" => l.helpAndSupport.toUpperCase(),
            "ABOUT DĒGLITCH" => l.aboutDeGlitch.toUpperCase(),
            "LOG OUT" => l.logOut.toUpperCase(),
            "LOG OUT?" => l.logOutQuestion.toUpperCase(),
            "ARE YOU SURE YOU WANT TO LOG OUT OF DĒGLITCH?" =>
              l.logoutPrompt.toUpperCase(),
            "CANCEL" => l.cancel.toUpperCase(),
            "CHOOSE LANGUAGE" => l.chooseLanguage.toUpperCase(),
            "LANGUAGE PREFERENCE SAVED." => l.languageSaved.toUpperCase(),
            "LANGUAGE SWITCHING IS NOT CONNECTED TO THE APP YET. CONNECT THE LOCALE CONTROLLER IN THE APP ROOT." =>
              l.languageChangeNotConfigured.toUpperCase(),
            "PREMIUM" => l.premium.toUpperCase(),
            "YOUR CONNECTIVITY TOOLKIT" =>
              l.yourConnectivityToolkit.toUpperCase(),
            "MANAGE TOOLS, CONNECTION BEHAVIOR AND SUPPORT." =>
              l.manageToolsDescription.toUpperCase(),
            "QUICK TOOLS" => l.quickTools.toUpperCase(),
            "RECOMMEND" => l.recommend.toUpperCase(),
            "FIND A BETTER ROUTE" => l.findBetterRoute.toUpperCase(),
            "HISTORY" => l.history.toUpperCase(),
            "CONNECTION PREFERENCES" => l.connectionPreferences.toUpperCase(),
            "AUTO-CONNECT" => l.autoConnect.toUpperCase(),
            "CONNECT AUTOMATICALLY WHEN ENABLED BY THE APP" =>
              l.autoConnectDescription.toUpperCase(),
            "LITE MODE" => l.liteMode.toUpperCase(),
            "REDUCE NON-ESSENTIAL BACKGROUND ACTIVITY" =>
              l.liteModeDescription.toUpperCase(),
            "DATA SAVER" => l.dataSaver.toUpperCase(),
            "LIMIT OPTIONAL BACKGROUND DATA USE" =>
              l.dataSaverDescription.toUpperCase(),
            "MORE OPTIONS" => l.moreOptions.toUpperCase(),
            "MANAGE SAVED CONNECTION PREFERENCES" =>
              l.manageSavedConnectionPreferences.toUpperCase(),
            "SPLIT TUNNELING" => l.splitTunneling.toUpperCase(),
            "CHOOSE WHICH APPS USE THE VPN" =>
              l.splitTunnelingDescription.toUpperCase(),
            "SOON" => l.soon.toUpperCase(),
            "REVIEW PERMISSIONS AND DATA CONTROLS" =>
              l.reviewPermissionsAndDataControls.toUpperCase(),
            "AI ASSISTANT" => l.aiAssistant.toUpperCase(),
            "GET HELP UNDERSTANDING YOUR CONNECTION" =>
              l.aiAssistantDescription.toUpperCase(),
            "NETWORK BOOST" => l.networkBoost.toUpperCase(),
            "CHECK AVAILABLE SIGNALS AND APPLY SUPPORTED OPTIMISATIONS." =>
              l.networkBoostDescription.toUpperCase(),
            "RESULTS DEPEND ON YOUR NETWORK, DEVICE, ENDPOINT AND SERVICE PROVIDER. NO FIXED SPEED INCREASE IS GUARANTEED." =>
              l.networkBoostDisclaimer.toUpperCase(),
            "ASK DĒGLITCH" => l.askAssistant.toUpperCase(),
            "SEND" => l.send.toUpperCase(),
            "HI! I CAN HELP EXPLAIN CONNECTION STATUS, DIAGNOSTICS, SERVER CHOICES, LITE MODE AND SUPPORTED SETTINGS." =>
              l.assistantGreeting.toUpperCase(),
            "THE ASSISTANT SERVICE IS NOT CONNECTED YET. YOU CAN STILL USE THE AVAILABLE APP SETTINGS." =>
              l.assistantUnavailable.toUpperCase(),
            "CONNECTION STATUS" => l.connectionStatus.toUpperCase(),
            "CONNECTED FOR" => l.connectedFor.toUpperCase(),
            "CONNECTION HEALTH" => l.connectionHealth.toUpperCase(),
            "SPEED" => l.speed.toUpperCase(),
            "STABILITY" => l.stability.toUpperCase(),
            "SECURITY" => l.security.toUpperCase(),
            "HIGH" => l.high.toUpperCase(),
            "STABLE" => l.stable.toUpperCase(),
            "PROTECTED" => l.protected.toUpperCase(),
            "AI RECOMMENDED" => l.aiRecommended.toUpperCase(),
            "ALL SERVERS" => l.allServers.toUpperCase(),
            "FAVORITES" => l.favorites.toUpperCase(),
            "RECOMMENDED" => l.recommended.toUpperCase(),
            "LOWEST MEASURED LATENCY" => l.lowestMeasuredLatency.toUpperCase(),
            "LATENCY" => l.latency.toUpperCase(),
            "PACKET LOSS" => l.packetLoss.toUpperCase(),
            "HEALTH SCORE" => l.healthScore.toUpperCase(),
            "OTHER AVAILABLE SERVERS" => l.otherAvailableServers.toUpperCase(),
            "BEST CHOICE" => l.bestChoice.toUpperCase(),
            "DIAGNOSTICS COMPLETE" => l.diagnosticsComplete.toUpperCase(),
            "ALL COMPLETED CHECKS HAVE RESULTS" =>
              l.checksHaveResults.toUpperCase(),
            "INTERNET CONNECTION" => l.internetConnection.toUpperCase(),
            "PACKET LOSS TEST" => l.packetLossTest.toUpperCase(),
            "LATENCY TEST" => l.latencyTest.toUpperCase(),
            "JITTER TEST" => l.jitterTest.toUpperCase(),
            "SERVER LOAD" => l.serverLoad.toUpperCase(),
            "VPN ENDPOINT" => l.vpnEndpoint.toUpperCase(),
            "UNAVAILABLE" => l.unavailable.toUpperCase(),
            "PASSED" => l.passed.toUpperCase(),
            "RUN AGAIN" => l.runAgain.toUpperCase(),
            "SERVER TELEMETRY IS NOT CONNECTED." =>
              l.serverTelemetryUnavailable.toUpperCase(),
            "LIVE TUNNEL STATUS IS NOT CONNECTED TO DIAGNOSTICS." =>
              l.tunnelStatusUnavailable.toUpperCase(),
            "ENABLED" => l.enabled.toUpperCase(),
            "DISABLED" => l.disabled.toUpperCase(),
            "I CAN EXPLAIN AVAILABLE MEASUREMENTS AND SUGGEST SUPPORTED CHECKS, BUT I CANNOT GUARANTEE A PARTICULAR SPEED INCREASE." =>
              l.aiResponseDisclaimer.toUpperCase(),
            "NETWORK BOOST STATUS" => l.networkBoostStatus.toUpperCase(),
            "NO DATA AVAILABLE" => l.noData.toUpperCase(),
            "CLEAR HISTORY" => l.clearHistory.toUpperCase(),
            "CLEAR" => l.clear.toUpperCase(),
            "SAVE" => l.save.toUpperCase(),
            "CLOSE" => l.close.toUpperCase(),
            "PERMISSION DENIED" => l.permissionDenied.toUpperCase(),
            "RETRY" => l.retry.toUpperCase(),
            "SOMETHING WENT WRONG. PLEASE TRY AGAIN." =>
              l.errorTryAgain.toUpperCase(),
            "NO SERVERS ARE AVAILABLE RIGHT NOW." => l.noServers.toUpperCase(),
            "PROFILE IMPORTED" => l.profileImported.toUpperCase(),
            "IMPORT/SELECT THE LOCAL PROFILE" =>
              l.importSelectProfile.toUpperCase(),
            "GAMING" => l.activityGaming.toUpperCase(),
            "STREAMING" => l.activityStreaming.toUpperCase(),
            "STUDYING" => l.activityStudy.toUpperCase(),
            "WORKING" => l.activityWork.toUpperCase(),
            "PRIVACY CONTROLS" => l.privacyControls.toUpperCase(),
            "NOTIFICATIONS" => l.notifications.toUpperCase(),
            "THE SELECTED LANGUAGE APPLIES THROUGHOUT THE APP AND IS REMEMBERED ON THIS DEVICE." =>
              l.languageRestartNote.toUpperCase(),
            "SMARTER CONNECTIVITY. A BETTER WAY FORWARD." =>
              l.aboutTagline.toUpperCase(),
            "SERVER DETAILS" => l.serverDetails.toUpperCase(),
            "RECONNECT" => l.reconnect.toUpperCase(),
            "DISCONNECT" => l.disconnect.toUpperCase(),
            "CONNECT" => l.connect.toUpperCase(),
            _ => null,
          };
    if (fromArb != null) return fromArb;

    // Localize simple dynamic UI templates while preserving user data and counts.
    final profileRemovalSuffix = '” from the saved profile list?';
    if (source.startsWith('Remove “') &&
        source.endsWith(profileRemovalSuffix)) {
      final profileName = source.substring(
        'Remove “'.length,
        source.length - profileRemovalSuffix.length,
      );
      return switch (locale) {
        'zh' => '从已保存的配置列表中移除“$profileName”？',
        'es' => '¿Quitar “$profileName” de la lista de perfiles guardados?',
        'fr' =>
          'Retirer « $profileName » de la liste des profils enregistrés ?',
        'ru' => 'Удалить «$profileName» из списка сохранённых профилей?',
        'kri' => 'Remove “$profileName” from di profile list we save?',
        _ => source,
      };
    }

    final removeSessions = RegExp(
      r'^This will remove (\d+) saved sessions?\. This action cannot be undone\.$',
    ).firstMatch(source);
    if (removeSessions != null) {
      final count = removeSessions.group(1)!;
      return switch (locale) {
        'zh' => '这将删除 $count 个已保存的会话。此操作无法撤销。',
        'es' =>
          'Esto eliminará $count sesiones guardadas. Esta acción no se puede deshacer.',
        'fr' =>
          'Cela supprimera $count sessions enregistrées. Cette action est irréversible.',
        'ru' =>
          'Будет удалено сохранённых сеансов: $count. Это действие нельзя отменить.',
        'kri' =>
          'Dis go delete $count saved session dem. Yu nɔ fit undo dis action.',
        _ => source,
      };
    }

    final sessionCount = RegExp(r'^(\d+) sessions?$').firstMatch(source);
    if (sessionCount != null) {
      final count = sessionCount.group(1)!;
      return switch (locale) {
        'zh' => '$count 个会话',
        'es' => '$count sesiones',
        'fr' => '$count sessions',
        'ru' => '$count сеансов',
        'kri' => '$count session dem',
        _ => source,
      };
    }

    // Localize fixed connection-notice copy without sending server names or
    // arbitrary native/plugin error details to the translation provider.
    const waitingSuffix = '. Waiting for server response.';
    const tunnelPrefix = 'Tunnel started for ';
    if (source.startsWith(tunnelPrefix) && source.endsWith(waitingSuffix)) {
      final serverName = source.substring(
        tunnelPrefix.length,
        source.length - waitingSuffix.length,
      );
      return '${translate(context, tunnelPrefix)}$serverName. '
          '${translate(context, 'Waiting for server response.')}';
    }
    for (final prefix in <String>[
      'Disconnected from ',
      'Connection verified to ',
      'Connection failed: ',
    ]) {
      if (source.startsWith(prefix)) {
        return '${translate(context, prefix)}${source.substring(prefix.length)}';
      }
    }

    final separator = RegExp(r'\s+·\s+');
    final profileParts = source.split(separator);
    if (profileParts.length == 2) {
      final left = translate(context, profileParts.first);
      final right = translate(context, profileParts.last);
      if (left != profileParts.first || right != profileParts.last) {
        return '$left · $right';
      }
    }

    final translated = _extra[locale]?[source];
    if (translated != null) return translated;

    if (source == source.toUpperCase()) {
      final localeEntries = _extra[locale];
      if (localeEntries != null) {
        for (final entry in localeEntries.entries) {
          if (entry.key.toUpperCase() == source) {
            return entry.value.toUpperCase();
          }
        }
      }
    }

    final sameWords = _extraKeyIgnoringCase(source);
    if (sameWords != null) {
      final value = _extra[locale]?[sameWords];
      if (value != null) {
        return source == source.toUpperCase() ? value.toUpperCase() : value;
      }
    }

    final bundled = DgUiCatalogue.translate(
      locale,
      source,
      (value) => _fallbackTranslate(context, value),
    );
    if (bundled != null) return bundled;

    final prefixes = _dynamicPrefixes[locale];
    if (prefixes != null) {
      for (final entry in prefixes.entries) {
        if (source.startsWith(entry.key)) {
          return '${entry.value}${source.substring(entry.key.length)}';
        }
      }
    }
    return source;
  }

  static const Map<String, Map<String, String>>
  _dynamicPrefixes = <String, Map<String, String>>{
    "zh": {
      "Could not update your password: ": "无法更新密码：",
      "Could not save language: ": "无法保存语言：",
      "Notification could not be published: ": "无法发布通知：",
      "Could not mark as read: ": "无法标记为已读：",
      "Could not save preference: ": "无法保存偏好：",
      "Could not save account information: ": "无法保存账户信息：",
      "Could not save preferences: ": "无法保存偏好：",
      "Version ": "版本 ",
      "DēGlitch v": "DēGlitch v",
      "Push notifications could not be enabled: ": "无法启用推送通知：",
      "Saved locally, but the connection test could not finish: ":
          "已在本地保存，但连接测试未能完成：",
      "Could not evaluate these priorities: ": "无法评估这些优先级：",
      "Unable to establish a secure connection to Firebase. ":
          "无法与 Firebase 建立安全连接。 ",
      "Please check your internet connection, device date and time, ":
          "请检查互联网连接、设备日期和时间，",
      "Connect to ": "连接到 ",
    },
    "es": {
      "Could not update your password: ":
          "No se pudo actualizar la contraseña: ",
      "Could not save language: ": "No se pudo guardar el idioma: ",
      "Notification could not be published: ":
          "No se pudo publicar la notificación: ",
      "Could not mark as read: ": "No se pudo marcar como leído: ",
      "Could not save preference: ": "No se pudo guardar la preferencia: ",
      "Could not save account information: ":
          "No se pudo guardar la información de la cuenta: ",
      "Could not save preferences: ":
          "No se pudieron guardar las preferencias: ",
      "Version ": "Versión ",
      "DēGlitch v": "DēGlitch v",
      "Push notifications could not be enabled: ":
          "No se pudieron activar las notificaciones push: ",
      "Saved locally, but the connection test could not finish: ":
          "Guardado localmente, pero no se pudo completar la prueba de conexión: ",
      "Could not evaluate these priorities: ":
          "No se pudieron evaluar estas prioridades: ",
      "Unable to establish a secure connection to Firebase. ":
          "No se pudo establecer una conexión segura con Firebase. ",
      "Please check your internet connection, device date and time, ":
          "Comprueba tu conexión a Internet, la fecha y hora del dispositivo, ",
      "Connect to ": "Conectar con ",
    },
    "fr": {
      "Could not update your password: ":
          "Impossible de mettre à jour le mot de passe : ",
      "Could not save language: ": "Impossible d’enregistrer la langue : ",
      "Notification could not be published: ":
          "Impossible de publier la notification : ",
      "Could not mark as read: ": "Impossible de marquer comme lu : ",
      "Could not save preference: ":
          "Impossible d’enregistrer la préférence : ",
      "Could not save account information: ":
          "Impossible d’enregistrer les informations du compte : ",
      "Could not save preferences: ":
          "Impossible d’enregistrer les préférences : ",
      "Version ": "Version ",
      "DēGlitch v": "DēGlitch v",
      "Push notifications could not be enabled: ":
          "Impossible d’activer les notifications push : ",
      "Saved locally, but the connection test could not finish: ":
          "Enregistré localement, mais le test de connexion n’a pas pu aboutir : ",
      "Could not evaluate these priorities: ":
          "Impossible d’évaluer ces priorités : ",
      "Unable to establish a secure connection to Firebase. ":
          "Impossible d’établir une connexion sécurisée à Firebase. ",
      "Please check your internet connection, device date and time, ":
          "Vérifiez votre connexion Internet ainsi que la date et l’heure de l’appareil, ",
      "Connect to ": "Se connecter à ",
    },
    "ru": {
      "Could not update your password: ": "Не удалось обновить пароль: ",
      "Could not save language: ": "Не удалось сохранить язык: ",
      "Notification could not be published: ":
          "Не удалось опубликовать уведомление: ",
      "Could not mark as read: ": "Не удалось отметить как прочитанное: ",
      "Could not save preference: ": "Не удалось сохранить настройку: ",
      "Could not save account information: ":
          "Не удалось сохранить данные аккаунта: ",
      "Could not save preferences: ": "Не удалось сохранить настройки: ",
      "Version ": "Версия ",
      "DēGlitch v": "DēGlitch v",
      "Push notifications could not be enabled: ":
          "Не удалось включить push-уведомления: ",
      "Saved locally, but the connection test could not finish: ":
          "Сохранено локально, но проверку подключения не удалось завершить: ",
      "Could not evaluate these priorities: ":
          "Не удалось оценить эти приоритеты: ",
      "Unable to establish a secure connection to Firebase. ":
          "Не удалось установить защищённое соединение с Firebase. ",
      "Please check your internet connection, device date and time, ":
          "Проверьте подключение к интернету, дату и время устройства, ",
      "Connect to ": "Подключиться к ",
    },
    "kri": {
      "Could not update your password: ": "Wi nɔ able fɔ update yu password: ",
      "Could not save language: ": "Wi nɔ able fɔ sev language: ",
      "Notification could not be published: ":
          "Wi nɔ able fɔ publish nɔtifikeshɔn: ",
      "Could not mark as read: ": "Wi nɔ able fɔ mark am as read: ",
      "Could not save preference: ": "Wi nɔ able fɔ sev preference: ",
      "Could not save account information: ":
          "Wi nɔ able fɔ sev yu akawnt info: ",
      "Could not save preferences: ": "Wi nɔ able fɔ sev preference dɛn: ",
      "Version ": "Version ",
      "DēGlitch v": "DēGlitch v",
      "Push notifications could not be enabled: ":
          "Wi nɔ able fɔ enable push nɔtifikeshɔn dɛn: ",
      "Saved locally, but the connection test could not finish: ":
          "Don sev local, but kɔnɛkshɔn test nɔ finish: ",
      "Could not evaluate these priorities: ":
          "Wi nɔ able fɔ chɛk dɛn priority: ",
      "Unable to establish a secure connection to Firebase. ":
          "Wi nɔ able fɔ make secure kɔnɛkshɔn wit Firebase. ",
      "Please check your internet connection, device date and time, ":
          "Chɛk yu intanɛt kɔnɛkshɔn, divays date ɛn time, ",
      "Connect to ": "Connect to ",
    },
  };
}

class DgText extends StatelessWidget {
  const DgText(
    this.data, {
    super.key,
    this.style,
    this.textAlign,
    this.textDirection,
    this.locale,
    this.softWrap,
    this.overflow,
    this.textScaler,
    this.maxLines,
    this.semanticsLabel,
    this.textWidthBasis,
    this.textHeightBehavior,
    this.strutStyle,
    this.selectionColor,
  });

  final String data;
  final TextStyle? style;
  final TextAlign? textAlign;
  final TextDirection? textDirection;
  final Locale? locale;
  final bool? softWrap;
  final TextOverflow? overflow;
  final TextScaler? textScaler;
  final int? maxLines;
  final String? semanticsLabel;
  final TextWidthBasis? textWidthBasis;
  final TextHeightBehavior? textHeightBehavior;
  final StrutStyle? strutStyle;
  final Color? selectionColor;

  @override
  Widget build(BuildContext context) => Text(
    DgUiText.translate(context, data),
    style: DgUiText.styleFor(context, style),
    textAlign: textAlign,
    textDirection: textDirection,
    locale: locale,
    softWrap: softWrap,
    overflow: overflow,
    textScaler: textScaler,
    maxLines: maxLines,
    semanticsLabel: semanticsLabel,
    textWidthBasis: textWidthBasis,
    textHeightBehavior: textHeightBehavior,
    strutStyle: strutStyle,
    selectionColor: selectionColor,
  );
}

/// Selectable app-owned text that participates in runtime localization.
class DgSelectableText extends StatelessWidget {
  const DgSelectableText(
    this.data, {
    super.key,
    this.style,
    this.textAlign,
    this.showCursor,
    this.autofocus = false,
    this.minLines,
    this.maxLines,
    this.cursorWidth = 2.0,
    this.cursorHeight,
    this.cursorRadius,
    this.scrollPhysics,
  });

  final String data;
  final TextStyle? style;
  final TextAlign? textAlign;
  final bool? showCursor;
  final bool autofocus;
  final int? minLines;
  final int? maxLines;
  final double cursorWidth;
  final double? cursorHeight;
  final Radius? cursorRadius;
  final ScrollPhysics? scrollPhysics;

  @override
  Widget build(BuildContext context) => SelectableText(
    DgUiText.translate(context, data),
    style: DgUiText.styleFor(context, style),
    textAlign: textAlign,
    showCursor: showCursor ?? false,
    autofocus: autofocus,
    minLines: minLines,
    maxLines: maxLines,
    cursorWidth: cursorWidth,
    cursorHeight: cursorHeight,
    cursorRadius: cursorRadius,
    scrollPhysics: scrollPhysics,
  );
}

/// Notifies localized UI consumers when a translation is fetched or restored
/// from the local cache. It wraps the router child without replacing navigation.
class DgTranslationScope extends InheritedNotifier<TranslationRuntime> {
  DgTranslationScope({super.key, required super.child})
    : super(notifier: TranslationRuntime.instance);
}

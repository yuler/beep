import type { LegalContent } from "@/content/types";

export const privacy: LegalContent = {
	zh: {
		title: "隐私政策",
		intro:
			"Beep 由个人开发者 Yuler 运营。这份政策说明 beep.yuler.cc 和 iOS App「Beep Up」会处理哪些数据。自托管的 Beep 由部署者负责，不适用本政策。",
		sections: [
			{
				title: "我们保存的数据",
				items: [
					"账号：邮箱、名称、时区，以及你加入的团队。",
					"内容：你创建的提醒、探针配置、运行结果和投递记录。",
					"登录会话：IP 地址和浏览器标识。",
					"通知渠道：浏览器推送订阅、iPhone 推送令牌和设备名称。",
					"执行器（如果你使用）：主机名、IP 地址、系统信息、任务结果和日志。",
				],
			},
			{
				title: "我们怎么使用",
				body: "这些数据只用来登录、执行提醒和探针、发送通知，以及排查故障。我们不投放广告，不做跨站跟踪，也不出售数据。",
			},
			{
				title: "会接触到数据的第三方",
				items: [
					"DeepSeek：用自然语言创建提醒时，你输入的文字、时区和当前时间会发送给它解析。用表单创建提醒不会发送。",
					"Apple 推送服务和浏览器厂商的推送服务：传送通知内容。",
					"邮件服务商：发送登录验证码和邮件通知。",
					"Gravatar：打开个人设置页时，用邮箱的哈希值加载头像。",
					"TestFlight：由 Apple 收集测试版的使用和崩溃信息，适用 Apple 的隐私政策。",
				],
			},
			{
				title: "Cookie 与本地存储",
				body: "网页使用 Cookie 保持登录并记住语言，用浏览器本地存储记住主题等设置。App 把收到的通知、已读和删除状态保存在你的 iPhone 上，配对令牌保存在系统钥匙串中。",
			},
			{
				title: "保存多久",
				body: "探针运行记录和渠道投递记录在 30 天后自动清理，设备授权请求在 7 天后清理。账号、提醒和其他内容会保留到你删除或要求我们删除为止。",
			},
			{
				title: "你的权利",
				body: "你可以随时删除提醒、探针和通知渠道。要导出数据或删除整个账号，请用注册邮箱写信给我们。",
			},
			{
				title: "政策变更",
				body: "政策更新后会在本页公布，并修改上方日期。",
			},
		],
	},
	en: {
		title: "Privacy policy",
		intro:
			"Beep is run by Yuler, an individual developer. This policy explains what data beep.yuler.cc and the iOS app “Beep Up” handle. Self-hosted copies of Beep are the responsibility of whoever runs them and aren't covered here.",
		sections: [
			{
				title: "Data we store",
				items: [
					"Account: your email, name, time zone and the teams you belong to.",
					"Content: the reminders you create, probe settings, run results and delivery records.",
					"Sign-in sessions: IP address and browser user agent.",
					"Notification channels: browser push subscriptions, iPhone push tokens and device names.",
					"Runners, if you use them: hostname, IP address, system details, job results and logs.",
				],
			},
			{
				title: "How we use it",
				body: "We use this data only to sign you in, run reminders and probes, send notifications and fix problems. We don't run ads, track you across sites or sell data.",
			},
			{
				title: "Third parties that handle data",
				items: [
					"DeepSeek: when you create a reminder in plain language, your text, time zone and the current time are sent there for parsing. Reminders created with the form are not.",
					"Apple's push service and browser vendors' push services: they carry the notification content.",
					"Our email provider: it sends sign-in codes and email notifications.",
					"Gravatar: your settings page loads an avatar using a hash of your email.",
					"TestFlight: Apple collects usage and crash data for beta builds under its own privacy policy.",
				],
			},
			{
				title: "Cookies and local storage",
				body: "The website uses cookies to keep you signed in and remember your language, and browser storage for settings such as the theme. The app keeps received notifications and their read and deleted state on your iPhone, and its pairing token in the system Keychain.",
			},
			{
				title: "How long we keep it",
				body: "Probe runs and channel delivery records are removed automatically after 30 days, and device authorization requests after 7 days. Your account, reminders and other content stay until you delete them or ask us to.",
			},
			{
				title: "Your choices",
				body: "You can delete reminders, probes and notification channels at any time. To export your data or delete your whole account, email us from your registered address.",
			},
			{
				title: "Changes",
				body: "We'll post updates on this page and change the date above.",
			},
		],
	},
};

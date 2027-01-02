import type { LegalContent } from "@/content/types";

export const terms: LegalContent = {
	zh: {
		title: "服务条款",
		intro:
			"使用 beep.yuler.cc 或 iOS App「Beep Up」，即表示你同意以下条款。服务由个人开发者 Yuler 运营。",
		sections: [
			{
				title: "账号",
				body: "你需要用自己的邮箱注册，并保管好登录验证码、访问令牌和设备。通过你的账号进行的操作由你负责。",
			},
			{
				title: "合理使用",
				items: [
					"只监控你拥有或有权检查的网站和服务。",
					"不要用 Beep 发送垃圾信息、骚扰他人或从事违法活动。",
					"不要攻击服务、绕过限制或影响其他用户。",
				],
			},
			{
				title: "不要用于紧急场景",
				body: "通知可能因网络、设备设置或第三方推送服务而延迟或丢失。不要把 Beep 作为医疗、人身安全或其他紧急事项的唯一提醒方式。",
			},
			{
				title: "测试版",
				body: "iOS App 目前是 TestFlight 测试版，可能有缺陷，功能会变化，每个测试版本也有有效期。",
			},
			{
				title: "你的内容",
				body: "你创建的内容归你所有。你允许我们为了提供服务而存储、处理和发送这些内容。",
			},
			{
				title: "开源代码",
				body: "Beep 的源代码以 MIT 许可证发布。本条款只约束我们运营的服务，不限制你依据该许可证使用代码。",
			},
			{
				title: "服务变更与终止",
				body: "我们可能调整或停止服务。你可以随时停止使用并要求删除账号。如果账号违反本条款，我们可能暂停它。",
			},
			{
				title: "责任限制",
				body: "服务按现状提供，不保证不中断或没有错误。在法律允许的范围内，我们不对因通知延迟、丢失或服务中断造成的间接损失负责。",
			},
			{
				title: "条款变更",
				body: "条款更新后会在本页公布。更新后继续使用，即表示你接受新条款。",
			},
		],
	},
	en: {
		title: "Terms of service",
		intro:
			"By using beep.yuler.cc or the iOS app “Beep Up”, you agree to these terms. The service is run by Yuler, an individual developer.",
		sections: [
			{
				title: "Your account",
				body: "Sign up with your own email address and keep your sign-in codes, access tokens and devices safe. You're responsible for what happens under your account.",
			},
			{
				title: "Fair use",
				items: [
					"Only monitor sites and services that you own or are allowed to check.",
					"Don't use Beep to send spam, harass people or break the law.",
					"Don't attack the service, bypass its limits or disrupt other users.",
				],
			},
			{
				title: "Not for emergencies",
				body: "Notifications can be late or lost because of networks, device settings or third-party push services. Don't rely on Beep as your only alert for medical, safety or other emergency needs.",
			},
			{
				title: "Beta software",
				body: "The iOS app is currently a TestFlight beta. It may have bugs, its features may change, and each beta build expires.",
			},
			{
				title: "Your content",
				body: "You own the content you create. You allow us to store, process and send it so that we can provide the service.",
			},
			{
				title: "Open source",
				body: "Beep's source code is released under the MIT licence. These terms cover only the service we run and don't limit your use of the code under that licence.",
			},
			{
				title: "Changes and ending the service",
				body: "We may change or stop the service. You can stop using it and ask us to delete your account at any time. We may suspend accounts that break these terms.",
			},
			{
				title: "Liability",
				body: "The service is provided as is, with no promise that it will be uninterrupted or error-free. As far as the law allows, we aren't liable for indirect losses caused by late or lost notifications or by downtime.",
			},
			{
				title: "Changes to these terms",
				body: "We'll post updates on this page. If you keep using Beep after an update, you accept the new terms.",
			},
		],
	},
};

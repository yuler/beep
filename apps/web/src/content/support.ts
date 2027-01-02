import type { LegalContent } from "@/content/types";

export const support: LegalContent = {
	zh: {
		title: "帮助与支持",
		intro: "先看看下面的常见情况。没解决的话，写信给我们。",
		sections: [
			{
				title: "iPhone 收不到通知",
				items: [
					"在系统设置中确认已允许 Beep Up 发送通知。",
					"打开 App 左上角的头像，查看投递状态，并发送一条测试通知。",
					"确认提醒的通知渠道里选中了这台 iPhone。",
				],
			},
			{
				title: "浏览器收不到通知",
				items: [
					"在网页版「设置 → 通知」中确认 Web Push 已开启。",
					"检查浏览器和操作系统是否都允许通知。",
				],
			},
			{
				title: "App 配对失败",
				body: "在 App 里重新点登录，在打开的网页中用同一个账号登录，核对设备码后批准。",
			},
			{
				title: "删除账号或导出数据",
				body: "请用注册邮箱写信给我们，并说明需要删除还是导出。",
			},
			{
				title: "反馈问题",
				body: "来信时请附上设备型号、系统版本、App 版本和出现问题的时间。代码相关的问题也可以在 GitHub 提 issue。",
			},
		],
	},
	en: {
		title: "Help and support",
		intro:
			"Check these common problems first. If you're still stuck, email us.",
		sections: [
			{
				title: "No notifications on iPhone",
				items: [
					"In iOS Settings, check that Beep Up is allowed to send notifications.",
					"Tap your avatar at the top left of the app to see delivery status and send a test notification.",
					"Check that this iPhone is selected in the reminder's notification channels.",
				],
			},
			{
				title: "No notifications in the browser",
				items: [
					"On the web, open Settings → Notifications and check that Web Push is on.",
					"Check that both your browser and your operating system allow notifications.",
				],
			},
			{
				title: "The app won't pair",
				body: "Tap log in again in the app, sign in to the same account on the page that opens, check the device code and approve it.",
			},
			{
				title: "Delete your account or export data",
				body: "Email us from your registered address and say which one you need.",
			},
			{
				title: "Report a problem",
				body: "Include your device model, system version, app version and when the problem happened. For code issues, you can also open an issue on GitHub.",
			},
		],
	},
};

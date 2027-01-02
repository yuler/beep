import { Smartphone } from "lucide-react";
import { SiteAuthButton } from "@/components/layout/site-auth-button";
import { Button, buttonVariants } from "@/components/ui/button";
import {
	ResponsiveDialog,
	ResponsiveDialogBody,
	ResponsiveDialogContent,
	ResponsiveDialogDescription,
	ResponsiveDialogHeader,
	ResponsiveDialogTitle,
	ResponsiveDialogTrigger,
} from "@/components/ui/responsive-dialog";
import { IOS_APP_URL } from "@/config";
import { useDevicePlatform } from "@/hooks/use-device-platform";
import { cn } from "@/lib/utils";
import { m } from "@/locale/paraglide/messages";

/** iPhone leads with TestFlight, desktop with the web app plus a QR code, Android is web only. */
export function AppCta({
	desktopApp = "dialog",
}: {
	/** "link" when a QR code is already on the page next to the buttons. */
	desktopApp?: "dialog" | "link";
}) {
	const platform = useDevicePlatform();
	const isIos = platform === "ios";

	const webButton = (
		<SiteAuthButton
			signInLabel={isIos ? m.marketing_cta_web() : m.common_get_started()}
			dashboardLabel={m.common_open_dashboard()}
			variant={isIos ? "ghost" : "solid"}
			size="lg"
			className="w-full sm:w-auto sm:px-6"
		/>
	);

	return (
		<div className="flex flex-col gap-3 sm:flex-row sm:flex-wrap">
			{isIos ? <TestFlightLink variant="solid" /> : null}
			{webButton}
			{platform === "desktop" ? (
				desktopApp === "dialog" ? (
					<AppDialog />
				) : (
					<TestFlightLink variant="ghost" />
				)
			) : null}
		</div>
	);
}

function TestFlightLink({ variant }: { variant: "solid" | "ghost" }) {
	return (
		<a
			href={IOS_APP_URL}
			target="_blank"
			rel="noopener"
			className={cn(
				buttonVariants({ variant, size: "lg" }),
				"w-full sm:w-auto sm:px-6",
			)}
		>
			<Smartphone aria-hidden="true" />
			{m.marketing_cta_testflight()}
			<BetaTag />
		</a>
	);
}

function BetaTag() {
	return (
		<span className="rounded-full border border-current px-1.5 text-[10px] leading-4 opacity-70">
			Beta
		</span>
	);
}

function AppDialog() {
	return (
		<ResponsiveDialog>
			<ResponsiveDialogTrigger
				render={
					<Button
						variant="ghost"
						size="lg"
						className="w-full sm:w-auto sm:px-6"
					/>
				}
			>
				<Smartphone aria-hidden="true" />
				{m.marketing_cta_get_ios()}
				<BetaTag />
			</ResponsiveDialogTrigger>
			<ResponsiveDialogContent className="sm:max-w-sm">
				<ResponsiveDialogHeader>
					<ResponsiveDialogTitle>
						{m.marketing_cta_get_ios()}
					</ResponsiveDialogTitle>
					<ResponsiveDialogDescription>
						{m.marketing_download_dialog_description()}
					</ResponsiveDialogDescription>
				</ResponsiveDialogHeader>
				<ResponsiveDialogBody className="flex flex-col items-center pb-5">
					<TestFlightQr className="size-48" />
					<a
						href={IOS_APP_URL}
						target="_blank"
						rel="noopener"
						className="text-sm text-gray underline underline-offset-4 hover:text-ink"
					>
						{IOS_APP_URL.replace("https://", "")}
					</a>
				</ResponsiveDialogBody>
			</ResponsiveDialogContent>
		</ResponsiveDialog>
	);
}

export function TestFlightQr({ className }: { className?: string }) {
	return (
		<img
			src="/testflight-qr.svg"
			alt={m.marketing_download_qr_alt()}
			width={192}
			height={192}
			loading="lazy"
			className={cn("rounded-xl border border-line bg-white", className)}
		/>
	);
}

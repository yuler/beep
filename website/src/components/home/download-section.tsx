import { AppCta, TestFlightQr } from "@/components/home/app-cta";
import { m } from "@/locale/paraglide/messages";

export function DownloadSection() {
	return (
		<section
			id="download"
			className="scroll-mt-14 border-t border-line bg-ground py-14 text-ink md:py-20"
		>
			<div className="mx-auto max-w-[1080px] px-4 md:px-6 lg:px-8">
				<div className="flex items-center justify-between gap-10 rounded-xl border border-line bg-surface p-6 shadow-card md:p-12">
					<div className="w-full max-w-lg">
						<h2 className="text-2xl font-semibold tracking-[-0.02em] sm:text-3xl">
							{m.marketing_download_title()}
						</h2>
						<p className="mt-3 mb-6 text-base text-gray">
							{m.marketing_download_description()}
						</p>
						<AppCta desktopApp="link" />
					</div>
					<div className="hidden shrink-0 flex-col items-center gap-3 md:flex">
						<TestFlightQr className="size-40" />
						<p className="text-[13px] text-gray">
							{m.marketing_download_qr_hint()}
						</p>
					</div>
				</div>
			</div>
		</section>
	);
}

import { AppCta } from "@/components/home/app-cta";
import { HeroDemo } from "@/components/home/hero-demo";
import { VideoDialog } from "@/components/home/video-dialog";
import { m } from "@/locale/paraglide/messages";

export function HeroSection() {
	return (
		<section className="bg-ground text-ink">
			<div className="mx-auto grid max-w-[1080px] items-center gap-10 px-4 py-10 md:grid-cols-2 md:gap-12 md:px-6 md:py-16 lg:px-8">
				<div className="flex flex-col gap-5">
					<p className="text-sm font-medium text-gray">
						{m.marketing_hero_eyebrow()}
					</p>
					<h1 className="text-4xl leading-[1.15] font-semibold tracking-[-0.03em] text-balance break-keep text-ink lg:text-5xl">
						{m.marketing_hero_title()}
					</h1>
					<p className="max-w-md text-base leading-relaxed text-gray">
						{m.marketing_hero_description()}
					</p>
					<div className="mt-1">
						<AppCta />
					</div>
					<VideoDialog />
					<p className="text-[13px] text-gray">{m.marketing_hero_note()}</p>
				</div>
				<HeroDemo />
			</div>
		</section>
	);
}

import { SiteAuthButton } from "@/components/layout/site-auth-button";
import { m } from "@/locale/paraglide/messages";
export function CtaSection() {
	return (
		<section className="border-t border-line py-16 px-5 text-center text-ink">
			<img
				src="/home/relax.webp"
				alt=""
				loading="lazy"
				width="960"
				height="640"
				className="mx-auto w-72 mix-blend-multiply dark:invert dark:mix-blend-screen"
			/>
			<h2 className="my-7 text-3xl font-semibold tracking-tight">
				{m.marketing_cta_title()}
			</h2>
			<SiteAuthButton
				signInLabel={m.common_get_started()}
				dashboardLabel={m.common_open_dashboard()}
				variant="solid"
				size="lg"
			/>
		</section>
	);
}

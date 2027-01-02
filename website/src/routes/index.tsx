import { createFileRoute } from "@tanstack/react-router";
import {
	DownloadSection,
	FaqSection,
	FeaturesSection,
	HeroSection,
	TestimonialsSection,
} from "@/components/home";
import { SiteLayout } from "@/components/layout";
import { m } from "@/locale/paraglide/messages";

export const Route = createFileRoute("/")({
	head: () => ({
		meta: [
			{ title: `${m.term_beep()} · ${m.marketing_hero_eyebrow()}` },
			{ name: "description", content: m.marketing_hero_description() },
		],
	}),
	component: Home,
});

function Home() {
	return (
		<SiteLayout header="bar">
			<main className="flex-1">
				<HeroSection />
				<FeaturesSection />
				{/* Local preview only until both authors confirm their quotes. */}
				{import.meta.env.DEV ? <TestimonialsSection /> : null}
				<FaqSection />
				<DownloadSection />
			</main>
		</SiteLayout>
	);
}

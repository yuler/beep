import { createFileRoute } from "@tanstack/react-router";
import {
	CtaSection,
	FaqSection,
	FeaturesSection,
	HeroSection,
} from "@/components/home";
import { SiteLayout } from "@/components/layout";

export const Route = createFileRoute("/")({ component: Home });

function Home() {
	return (
		<SiteLayout header="bar">
			<main className="flex-1">
				<HeroSection />
				<FeaturesSection />
				<FaqSection />
				<CtaSection />
			</main>
		</SiteLayout>
	);
}

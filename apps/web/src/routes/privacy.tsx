import { createFileRoute } from "@tanstack/react-router";
import { LegalPage, legalHead } from "@/components/layout/legal-page";
import { privacy } from "@/content/privacy";

export const Route = createFileRoute("/privacy")({
	head: () => legalHead(privacy),
	component: () => <LegalPage content={privacy} />,
});

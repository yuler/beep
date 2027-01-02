import { createFileRoute } from "@tanstack/react-router";
import { LegalPage, legalHead } from "@/components/layout/legal-page";
import { terms } from "@/content/terms";

export const Route = createFileRoute("/terms")({
	head: () => legalHead(terms),
	component: () => <LegalPage content={terms} />,
});

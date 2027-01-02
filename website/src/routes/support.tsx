import { createFileRoute } from "@tanstack/react-router";
import { LegalPage, legalHead } from "@/components/layout/legal-page";
import { support } from "@/content/support";

export const Route = createFileRoute("/support")({
	head: () => legalHead(support),
	component: () => <LegalPage content={support} dated={false} />,
});

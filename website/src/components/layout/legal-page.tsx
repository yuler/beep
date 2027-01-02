import { SiteLayout } from "@/components/layout/site-layout";
import { SUPPORT_EMAIL } from "@/config";
import type { LegalContent } from "@/content/types";
import { getLocale, m } from "@/lib/locale";

export function legalHead(content: LegalContent) {
	const { title, intro } = content[getLocale()];
	return {
		meta: [
			{ title: `${title} · ${m.term_beep()}` },
			{ name: "description", content: intro },
		],
	};
}

export function LegalPage({
	content,
	dated = true,
}: {
	content: LegalContent;
	dated?: boolean;
}) {
	const { title, intro, sections } = content[getLocale()];

	return (
		<SiteLayout>
			<main className="mx-auto w-full max-w-[720px] flex-1 px-4 py-10 md:px-6 md:py-16">
				<h1 className="text-3xl font-semibold tracking-[-0.03em] text-ink">
					{title}
				</h1>
				{dated ? (
					<p className="mt-2 text-sm text-gray">
						{m.marketing_legal_updated()}
					</p>
				) : null}
				<p className="mt-5 text-base leading-relaxed text-gray">{intro}</p>
				<a
					href={`mailto:${SUPPORT_EMAIL}`}
					className="mt-3 inline-block text-base text-ink underline underline-offset-4"
				>
					{SUPPORT_EMAIL}
				</a>

				<div className="mt-10 space-y-8">
					{sections.map((section) => (
						<section key={section.title}>
							<h2 className="text-lg font-semibold text-ink">
								{section.title}
							</h2>
							{section.body ? (
								<p className="mt-2 text-base leading-relaxed text-gray">
									{section.body}
								</p>
							) : null}
							{section.items ? (
								<ul className="mt-2 list-disc space-y-1.5 pl-5 text-base leading-relaxed text-gray">
									{section.items.map((item) => (
										<li key={item}>{item}</li>
									))}
								</ul>
							) : null}
						</section>
					))}
				</div>
			</main>
		</SiteLayout>
	);
}

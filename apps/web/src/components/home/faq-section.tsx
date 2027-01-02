import { ChevronDown } from "lucide-react";
import { SUPPORT_EMAIL } from "@/config";
import { m } from "@/locale/paraglide/messages";

const faqs = [
	{ q: m.marketing_faq_q1, a: m.marketing_faq_a1 },
	{ q: m.marketing_faq_q2, a: m.marketing_faq_a2 },
	{ q: m.marketing_faq_q3, a: m.marketing_faq_a3 },
	{ q: m.marketing_faq_q4, a: m.marketing_faq_a4 },
	{ q: m.marketing_faq_q5, a: m.marketing_faq_a5 },
	{ q: m.marketing_faq_q6, a: m.marketing_faq_a6 },
] as const;

export function FaqSection() {
	return (
		<section
			id="faq"
			className="scroll-mt-14 border-t border-line bg-ground py-14 text-ink md:py-20"
		>
			<div className="mx-auto grid max-w-[1080px] gap-8 px-4 md:grid-cols-[1fr_2fr] md:gap-12 md:px-6 lg:px-8">
				<div>
					<h2 className="text-2xl font-semibold tracking-[-0.02em] sm:text-3xl">
						{m.marketing_faq_title()}
					</h2>
					<p className="mt-3 text-base text-gray">
						{m.marketing_faq_description()}
					</p>
					<a
						href={`mailto:${SUPPORT_EMAIL}`}
						className="mt-2 inline-block text-sm text-ink underline underline-offset-4"
					>
						{SUPPORT_EMAIL}
					</a>
				</div>

				<div className="divide-y divide-line self-start overflow-hidden rounded-xl border border-line bg-surface shadow-card">
					{faqs.map(({ q, a }, index) => (
						<details key={q()} name="faq" open={index === 0} className="group">
							<summary className="flex min-h-14 cursor-pointer list-none items-center justify-between gap-4 px-5 py-4 text-base font-medium text-ink hover:bg-hover focus-visible:-outline-offset-2 [&::-webkit-details-marker]:hidden">
								{q()}
								<ChevronDown
									className="size-4 shrink-0 text-gray transition-transform duration-150 group-open:rotate-180"
									aria-hidden="true"
								/>
							</summary>
							<p className="px-5 pb-5 text-sm leading-relaxed text-gray">
								{a()}
							</p>
						</details>
					))}
				</div>
			</div>
		</section>
	);
}

import { Avatar, AvatarFallback, AvatarImage } from "@/components/ui/avatar";
import { Card } from "@/components/ui/card";
import { m } from "@/locale/paraglide/messages";

const testimonials = [
	{
		id: "jianwu",
		quote: m.marketing_testimonial_2_quote,
		author: m.marketing_testimonial_2_author,
		role: m.marketing_testimonial_2_role,
		initials: "JW",
	},
	{
		id: "gonghui",
		quote: m.marketing_testimonial_3_quote,
		author: m.marketing_testimonial_3_author,
		role: m.marketing_testimonial_3_role,
		initials: "GH",
	},
] as const;

export function TestimonialsSection() {
	return (
		<section className="border-t border-line bg-ground py-14 text-ink md:py-20">
			<div className="mx-auto max-w-[1080px] px-4 md:px-6 lg:px-8">
				<h2 className="text-2xl font-semibold tracking-[-0.02em] sm:text-3xl">
					{m.marketing_testimonials_title()}
				</h2>
				<div className="mt-8 grid gap-4 md:grid-cols-2">
					{testimonials.map(({ id, quote, author, role, initials }) => (
						<Card key={id} className="justify-between gap-6 p-5 md:p-6">
							<blockquote className="text-base leading-relaxed text-ink">
								{quote()}
							</blockquote>
							<div className="flex items-center gap-3">
								<Avatar size="sm">
									<AvatarImage src={`/avatars/${id}.png`} alt="" />
									<AvatarFallback>{initials}</AvatarFallback>
								</Avatar>
								<div className="min-w-0">
									<div className="truncate text-sm font-medium">{author()}</div>
									<div className="truncate text-[13px] text-gray">{role()}</div>
								</div>
							</div>
						</Card>
					))}
				</div>
			</div>
		</section>
	);
}

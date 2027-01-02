import type { Locale } from "@/lib/locale";

export interface LegalSection {
	title: string;
	body?: string;
	items?: string[];
}

export interface LegalDocument {
	title: string;
	intro: string;
	sections: LegalSection[];
}

export type LegalContent = Record<Locale, LegalDocument>;

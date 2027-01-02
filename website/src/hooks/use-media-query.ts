import { useSyncExternalStore } from "react";

/** False during SSR and hydration, then follows the media query. */
export function useMediaQuery(query: string): boolean {
	return useSyncExternalStore(
		(onStoreChange) => {
			const media = window.matchMedia(query);
			media.addEventListener("change", onStoreChange);
			return () => media.removeEventListener("change", onStoreChange);
		},
		() => window.matchMedia(query).matches,
		() => false,
	);
}

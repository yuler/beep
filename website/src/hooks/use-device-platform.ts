import { useSyncExternalStore } from "react";

export type DevicePlatform = "ios" | "android" | "desktop";

function detectPlatform(): DevicePlatform {
	const { userAgent, maxTouchPoints } = navigator;
	if (/android/i.test(userAgent)) return "android";
	if (/iphone|ipad|ipod/i.test(userAgent)) return "ios";
	// iPadOS Safari identifies itself as a Mac.
	if (/macintosh/i.test(userAgent) && maxTouchPoints > 1) return "ios";
	return "desktop";
}

const subscribe = () => () => {};

/** "desktop" during SSR and hydration, then the visitor's real platform. */
export function useDevicePlatform(): DevicePlatform {
	return useSyncExternalStore(subscribe, detectPlatform, () => "desktop");
}

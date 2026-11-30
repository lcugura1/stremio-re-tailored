// Copyright (C) 2017-2026 Smart code 203358507

// Turns notched mouse-wheel steps into an eased glide. Trackpads already
// scroll smoothly and are left alone, as are horizontal and zoom gestures.

// Fraction of the remaining distance covered each frame
const EASE = 0.12;
// Below this many pixels the animation snaps to its target and stops
const SNAP_DISTANCE = 0.5;
// Pixel deltas smaller than this come from trackpads, not wheel notches
const MIN_WHEEL_DELTA = 50;
const LINE_HEIGHT = 40;

type ScrollState = {
    current: number,
    target: number,
    frame: number | null,
};

const states = new WeakMap<HTMLElement, ScrollState>();

const canScroll = (element: HTMLElement, direction: number) => {
    const { overflowY } = getComputedStyle(element);
    if (overflowY !== 'auto' && overflowY !== 'scroll') {
        return false;
    }

    const max = element.scrollHeight - element.clientHeight;
    return direction > 0 ? element.scrollTop < max - 1 : element.scrollTop > 0;
};

const findScrollable = (target: EventTarget | null, direction: number) => {
    let element = target instanceof Element ? target : null;
    while (element !== null && element !== document.documentElement) {
        if (element instanceof HTMLElement && canScroll(element, direction)) {
            return element;
        }

        element = element.parentElement;
    }

    return null;
};

const toPixels = (event: WheelEvent, element: HTMLElement) => {
    switch (event.deltaMode) {
        case WheelEvent.DOM_DELTA_LINE:
            return event.deltaY * LINE_HEIGHT;
        case WheelEvent.DOM_DELTA_PAGE:
            return event.deltaY * element.clientHeight;
        default:
            return event.deltaY;
    }
};

const animate = (element: HTMLElement, state: ScrollState) => {
    const step = () => {
        const remaining = state.target - state.current;
        if (Math.abs(remaining) < SNAP_DISTANCE) {
            element.scrollTop = state.target;
            state.frame = null;
            return;
        }

        state.current += remaining * EASE;
        element.scrollTop = state.current;
        state.frame = requestAnimationFrame(step);
    };

    state.frame = requestAnimationFrame(step);
};

const onWheel = (event: WheelEvent) => {
    if (
        event.defaultPrevented ||
        event.ctrlKey ||
        event.shiftKey ||
        Math.abs(event.deltaX) > Math.abs(event.deltaY) ||
        (event.deltaMode === WheelEvent.DOM_DELTA_PIXEL && Math.abs(event.deltaY) < MIN_WHEEL_DELTA)
    ) {
        return;
    }

    const direction = Math.sign(event.deltaY);
    const element = findScrollable(event.target, direction);
    if (element === null) {
        return;
    }

    event.preventDefault();

    let state = states.get(element);
    if (state === undefined) {
        state = { current: element.scrollTop, target: element.scrollTop, frame: null };
        states.set(element, state);
    }

    // The user may have scrolled another way (scrollbar, keyboard) since the last glide
    if (state.frame === null) {
        state.current = element.scrollTop;
        state.target = element.scrollTop;
    }

    const max = element.scrollHeight - element.clientHeight;
    state.target = Math.max(0, Math.min(max, state.target + toPixels(event, element)));

    if (state.frame === null) {
        animate(element, state);
    }
};

const smoothWheelScroll = () => {
    const enabled = !window.matchMedia('(prefers-reduced-motion: reduce)').matches;
    if (enabled) {
        document.addEventListener('wheel', onWheel, { passive: false });
    }

    return () => document.removeEventListener('wheel', onWheel);
};

export default smoothWheelScroll;

// Copyright (C) 2017-2026 Smart code 203358507

// Minimal typings for the Phosphor icons used by the adapter. Phosphor ships its own,
// but they omit file extensions and fail to resolve under nodenext module resolution.
declare module 'phosphor-icons' {
    import type { ForwardRefExoticComponent, RefAttributes } from 'react';

    export type IconWeight = 'thin' | 'light' | 'regular' | 'bold' | 'fill' | 'duotone';

    export type Icon = ForwardRefExoticComponent<{
        className?: string,
        weight?: IconWeight,
    } & RefAttributes<SVGSVGElement>>;

    export const ArrowClockwise: Icon;
    export const ArrowCounterClockwise: Icon;
    export const ArrowLeft: Icon;
    export const Gauge: Icon;
    export const ArrowSquareOut: Icon;
    export const Books: Icon;
    export const Broadcast: Icon;
    export const CalendarBlank: Icon;
    export const CaretDown: Icon;
    export const CaretLeft: Icon;
    export const CaretRight: Icon;
    export const CaretUp: Icon;
    export const Check: Icon;
    export const Clock: Icon;
    export const Compass: Icon;
    export const CornersIn: Icon;
    export const CornersOut: Icon;
    export const DotsSixVertical: Icon;
    export const DotsThree: Icon;
    export const DotsThreeVertical: Icon;
    export const DownloadSimple: Icon;
    export const Eye: Icon;
    export const FilmSlate: Icon;
    export const FilmStrip: Icon;
    export const GearSix: Icon;
    export const Globe: Icon;
    export const Heart: Icon;
    export const House: Icon;
    export const Keyboard: Icon;
    export const LinkSimple: Icon;
    export const List: Icon;
    export const ListBullets: Icon;
    export const Lock: Icon;
    export const MagnifyingGlass: Icon;
    export const Magnet: Icon;
    export const Minus: Icon;
    export const MonitorPlay: Icon;
    export const Pause: Icon;
    export const Play: Icon;
    export const Plus: Icon;
    export const PuzzlePiece: Icon;
    export const Question: Icon;
    export const Screencast: Icon;
    export const ShareNetwork: Icon;
    export const SignOut: Icon;
    export const SkipForward: Icon;
    export const SlidersHorizontal: Icon;
    export const SpeakerHigh: Icon;
    export const SpeakerLow: Icon;
    export const SpeakerNone: Icon;
    export const SpeakerSlash: Icon;
    export const SpeakerX: Icon;
    export const SquaresFour: Icon;
    export const Subtitles: Icon;
    export const Television: Icon;
    export const ThumbsUp: Icon;
    export const Trash: Icon;
    export const User: Icon;
    export const UserCircle: Icon;
    export const Warning: Icon;
    export const Waveform: Icon;
    export const X: Icon;
}

// Copyright (C) 2017-2026 Smart code 203358507

// Drop-in replacement for '@stremio/stremio-icons/react' (aliased in webpack.config.js)
// that draws Phosphor icons. Names without a Phosphor counterpart, such as brand
// logos, fall back to the original Stremio icon.

import React, { forwardRef, memo } from 'react';
import {
    ArrowClockwise,
    ArrowCounterClockwise,
    ArrowLeft,
    ArrowSquareOut,
    Books,
    Broadcast,
    CalendarBlank,
    CaretDown,
    CaretLeft,
    CaretRight,
    CaretUp,
    Check,
    Clock,
    Compass,
    CornersIn,
    CornersOut,
    DotsSixVertical,
    DotsThree,
    DotsThreeVertical,
    DownloadSimple,
    Eye,
    FilmSlate,
    FilmStrip,
    Gauge,
    GearSix,
    Globe,
    Heart,
    House,
    Keyboard,
    LinkSimple,
    List,
    ListBullets,
    Lock,
    MagnifyingGlass,
    Magnet,
    Minus,
    MonitorPlay,
    Pause,
    Play,
    Plus,
    PuzzlePiece,
    Question,
    Screencast,
    ShareNetwork,
    SignOut,
    SkipForward,
    SlidersHorizontal,
    SpeakerHigh,
    SpeakerLow,
    SpeakerNone,
    SpeakerSlash,
    SpeakerX,
    SquaresFour,
    Subtitles,
    Television,
    ThumbsUp,
    Trash,
    User,
    UserCircle,
    Warning,
    Waveform,
    X,
} from 'phosphor-icons';
import type { Icon as PhosphorIcon, IconWeight } from 'phosphor-icons';
import StremioIcon from 'stremio-icons-original';

type Props = {
    className?: string,
    name: string,
};

type Mapping = [PhosphorIcon, IconWeight];

// Stremio pairs a filled name ('library') with an outlined one ('library-outline');
// Phosphor expresses the same pair through its 'fill' and 'regular' weights
const ICONS: Record<string, Mapping> = {
    'home': [House, 'fill'],
    'home-outline': [House, 'regular'],
    'discover': [Compass, 'fill'],
    'discover-outline': [Compass, 'regular'],
    'library': [Books, 'fill'],
    'library-outline': [Books, 'regular'],
    'calendar': [CalendarBlank, 'fill'],
    'calendar-outline': [CalendarBlank, 'regular'],
    'calendar-thin': [CalendarBlank, 'light'],
    'addons': [PuzzlePiece, 'fill'],
    'addons-outline': [PuzzlePiece, 'regular'],
    'settings': [GearSix, 'fill'],
    'settings-outline': [GearSix, 'regular'],
    'movies': [FilmStrip, 'fill'],
    'movies-outline': [FilmStrip, 'regular'],
    'series': [MonitorPlay, 'fill'],
    'series-outline': [MonitorPlay, 'regular'],
    'channels': [Broadcast, 'fill'],
    'channels-outline': [Broadcast, 'regular'],
    'tv': [Television, 'regular'],
    'person': [User, 'fill'],
    'person-outline': [User, 'regular'],
    'account': [UserCircle, 'regular'],
    'heart': [Heart, 'fill'],
    'heart-outline': [Heart, 'regular'],
    'thumbs-up': [ThumbsUp, 'fill'],
    'thumbs-up-outline': [ThumbsUp, 'regular'],
    'play': [Play, 'fill'],
    'pause': [Pause, 'fill'],
    'skip-forward': [SkipForward, 'fill'],
    'next': [SkipForward, 'regular'],
    'speed': [Gauge, 'regular'],
    'arrow-back': [ArrowLeft, 'regular'],
    // Player seek buttons; the step in seconds is drawn over them
    'seek-backward': [ArrowCounterClockwise, 'regular'],
    'seek-forward': [ArrowClockwise, 'regular'],
    'search': [MagnifyingGlass, 'bold'],
    'close': [X, 'bold'],
    'add': [Plus, 'bold'],
    'remove': [Minus, 'bold'],
    'checkmark': [Check, 'bold'],
    'chevron-back': [CaretLeft, 'bold'],
    'chevron-forward': [CaretRight, 'bold'],
    'chevron-up': [CaretUp, 'bold'],
    'chevron-down': [CaretDown, 'bold'],
    'caret-down': [CaretDown, 'fill'],
    'caret-up': [CaretUp, 'fill'],
    'caret-left': [CaretLeft, 'fill'],
    'caret-right': [CaretRight, 'fill'],
    'more-vertical': [DotsThreeVertical, 'bold'],
    'more-horizontal': [DotsThree, 'bold'],
    'maximize': [CornersOut, 'regular'],
    'minimize': [CornersIn, 'regular'],
    'trailer': [FilmSlate, 'regular'],
    'eye': [Eye, 'regular'],
    'share': [ShareNetwork, 'regular'],
    'subtitles': [Subtitles, 'regular'],
    'audio-tracks': [Waveform, 'regular'],
    'cast': [Screencast, 'regular'],
    'volume-high': [SpeakerHigh, 'regular'],
    'volume-medium': [SpeakerLow, 'regular'],
    'volume-low': [SpeakerNone, 'regular'],
    'volume-mute': [SpeakerX, 'regular'],
    'volume-off': [SpeakerSlash, 'regular'],
    'download': [DownloadSimple, 'regular'],
    'bin': [Trash, 'regular'],
    'lock': [Lock, 'regular'],
    'link': [LinkSimple, 'regular'],
    'warning': [Warning, 'regular'],
    'help': [Question, 'regular'],
    'exit': [SignOut, 'regular'],
    'filters': [SlidersHorizontal, 'regular'],
    'replay': [ArrowCounterClockwise, 'regular'],
    'reset': [ArrowCounterClockwise, 'regular'],
    'magnet-link': [Magnet, 'regular'],
    'open-in-browser': [ArrowSquareOut, 'regular'],
    'drag-handle': [DotsSixVertical, 'bold'],
    'keyboard': [Keyboard, 'regular'],
    'grid': [SquaresFour, 'regular'],
    'list': [List, 'regular'],
    'episodes': [ListBullets, 'regular'],
    'network': [Globe, 'regular'],
    'clock': [Clock, 'regular'],
};

const Icon = forwardRef<SVGSVGElement, Props>(({ className, name }, ref) => {
    const mapping = ICONS[name];
    if (mapping === undefined) {
        return <StremioIcon ref={ref} className={className} name={name} />;
    }

    const [Component, weight] = mapping;
    return <Component ref={ref} className={className} weight={weight} />;
});

Icon.displayName = 'Icon';

export default memo(Icon);

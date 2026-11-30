// Copyright (C) 2017-2026 Smart code 203358507

import { useMemo } from 'react';
import useModelState from 'stremio/common/useModelState';

type StreamGroup = {
    addon: Addon,
    name: string,
    streams: Stream[],
};

type StreamsByAddon = {
    groups: StreamGroup[],
    loadingCount: number,
    total: number,
};

const mapTitles = (ctx: Ctx) => ({
    titles: ctx.contentSettings
        .filter(({ group, title }) => group === 'Streams' && typeof title === 'string' && title.length > 0)
        .map(({ addon, title }) => ({ transportUrl: addon.transportUrl, title: title as string })),
});

// Quality listed first within each addon's streams; addons such as Torrentio put
// it in the stream name, and the description usually carries the release name
const PREFERRED_QUALITY = /\b1080p\b/i;

const isPreferredQuality = ({ name, description }: Stream) => {
    return PREFERRED_QUALITY.test(name ?? '') || PREFERRED_QUALITY.test(description ?? '');
};

// Stable: streams keep the addon's own order within each half
const preferQuality = (streams: Stream[]) => [
    ...streams.filter(isPreferredQuality),
    ...streams.filter((stream) => !isPreferredQuality(stream)),
];

const useStreamsByAddon = (streams: MetaDetails['streams']): StreamsByAddon => {
    const { titles } = useModelState({ model: 'ctx', action: null, map: mapTitles }) as ReturnType<typeof mapTitles>;
    return useMemo(() => {
        const groups: StreamGroup[] = [];
        let loadingCount = 0;
        let total = 0;
        streams.forEach(({ addon, content }) => {
            if (content.type === 'Loading') {
                loadingCount++;
            } else if (content.type === 'Ready' && content.content.length > 0) {
                const name = titles.find(({ transportUrl }) => transportUrl === addon.transportUrl)?.title ?? addon.manifest.name;
                groups.push({ addon, name, streams: preferQuality(content.content) });
                total += content.content.length;
            }
        });

        return {
            groups,
            loadingCount,
            total,
        };
    }, [streams, titles]);
};

export type { StreamGroup };
export default useStreamsByAddon;

import { createThemeManager, Platform } from '@stremio/themes';

const STYLESHEET_ID = 'theme';

type CustomTheme = {
    manifest: {
        id: string,
        name: string,
        scheme: string,
    },
    variables: Record<string, string>,
};

// Near-black charcoal with a cool navy tint and a soft indigo accent that follows the
// background's hue while staying clear of the green play and yellow IMDb colors
const midnight: CustomTheme = {
    manifest: {
        id: 'midnight',
        name: 'Midnight',
        scheme: 'dark',
    },
    variables: {
        'background-color-primary': 'rgb(7, 8, 12)',
        'background-color-secondary': 'rgb(18, 24, 38)',
        'foreground-color-primary': 'rgb(245, 247, 250)',
        'foreground-color-secondary': 'rgb(176, 184, 198)',
        'surface-background-color': 'rgba(255, 255, 255, 0.06)',
        'overlay-background-color': 'rgba(12, 16, 24, 0.55)',
        'modal-background-color': 'rgb(14, 18, 27)',
        'modal-backdrop-color': 'rgba(4, 6, 10, 0.6)',
        'drop-shadow-color': 'rgba(0, 0, 0, 0.5)',
        'accent-background-color': 'rgb(129, 140, 248)',
        'accent-foreground-color': 'rgb(12, 14, 32)',
        'action-background-color': 'rgb(34, 197, 94)',
        'action-foreground-color': 'rgb(249, 249, 249)',
        'notice-color': 'rgb(250, 204, 21)',
        'filters-color': 'rgb(129, 140, 248)',
        'success-color': 'rgb(74, 222, 128)',
        'warning-color': 'rgb(251, 146, 60)',
        'danger-color': 'rgb(239, 68, 68)',
    },
};

const CUSTOM_THEMES = [midnight];

const builtIn = createThemeManager(Platform.DESKTOP);

const toCSS = ({ variables }: CustomTheme) => {
    const properties = Object.entries(variables)
        .map(([key, value]) => `--${key}: ${value};`)
        .join(' ');

    return `:root { ${properties} }`;
};

const list = () => [
    ...CUSTOM_THEMES.map(({ manifest, variables }) => ({
        manifest,
        colors: {
            backgroundPrimary: variables['background-color-primary'],
            backgroundSecondary: variables['background-color-secondary'],
            foreground: variables['foreground-color-primary'],
            surface: variables['surface-background-color'],
            accent: variables['accent-background-color'],
        },
    })),
    ...builtIn.list(),
];

const set = (id: string = midnight.manifest.id) => {
    const custom = CUSTOM_THEMES.find(({ manifest }) => manifest.id === id);
    if (!custom) {
        builtIn.set(id);
        return;
    }

    let style = document.getElementById(STYLESHEET_ID);
    if (!(style instanceof HTMLStyleElement)) {
        style = document.createElement('style');
        style.id = STYLESHEET_ID;
        document.head.appendChild(style);
    }

    style.textContent = toCSS(custom);
};

set();

export default {
    default: midnight.manifest.id,
    list,
    set,
};

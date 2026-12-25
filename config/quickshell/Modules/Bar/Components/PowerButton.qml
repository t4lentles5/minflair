import qs.Core
import qs.Core.Services
import qs.Modules.Bar

BarButton {
    icon: "power"
    iconSize: DisplayProfileService.gameModeActive ? Constants.sizeLg : Constants.barPaddedIconSize
    backgroundColor: AppState.isWidgetOpen(widgetId) ? Theme.accent : Theme.bgSecondary
    hoverBackgroundColor: AppState.isWidgetOpen(widgetId) ? Theme.accent : Theme.bgHover
    iconColor: AppState.isWidgetOpen(widgetId) ? Theme.opaqueBg : Theme.fg
    hasBackground: true
    widgetId: "powerMenu"
}

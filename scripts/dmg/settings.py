# How the install window looks, for dmgbuild. scripts/release.sh runs it:
#   dmgbuild -s scripts/dmg/settings.py -D settings=<this file> -D app=<dotPen.app> dotPen <the .dmg>
# background.tiff is drawn by scripts/dmg/background.py; the places below match it.
import os.path

here = os.path.dirname(os.path.abspath(defines["settings"]))  # noqa: F821
app = defines["app"]  # noqa: F821

format = "UDZO"
filesystem = "HFS+"
files = [app]
symlinks = {"Applications": "/Applications"}
# The disk carries the app's own icon.
icon = os.path.join(app, "Contents", "Resources", "AppIcon.icns")

background = os.path.join(here, "background.tiff")
# The picture is 660 by 400; the title bar adds to the height.
window_rect = ((200, 160), (660, 428))
default_view = "icon-view"
show_status_bar = False
show_tab_view = False
show_toolbar = False
show_pathbar = False
show_sidebar = False
show_icon_preview = False
include_icon_view_settings = True
arrange_by = None
icon_size = 128
text_size = 13
label_pos = "bottom"
icon_locations = {"dotPen.app": (165, 160), "Applications": (495, 160)}

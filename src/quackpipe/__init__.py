# my_package/__init__.py
import pkgutil
import importlib
import pathlib

# Get the current package's path and name
__path__ = __path__  # required for pkgutil to work properly
__name__ = __name__

for loader, module_name, is_pkg in pkgutil.walk_packages(__path__, prefix=__name__ + "."):
    importlib.import_module(module_name)
 
# Contributing

To add a new plugin to the directory:

1. Fork the repo (create a new branch as well if you want)
1. Modify `plugins.json` by adding your plugin (do not edit `README.md`, it will be automatically generated once your change is merged)
1. Push your changes to your fork and [submit a pull request](https://github.com/sketchplugins/plugin-directory/compare/)

## Add an icon

Add an `icon` field to your entry so your plugin stands out on [our website](https://www.sketch.com/plugins/) and in the Mac app:

```json
"icon": "https://raw.githubusercontent.com/your-name/your-plugin/main/icon.png"
```

- Use a direct `https://` link to a PNG, JPEG, or WebP file (SVG doesn’t work)
- Make it square, at least 128 × 128 px, and smaller than 2 MB

Without one, we show your GitHub avatar or a generic icon.

Thanks in advance!

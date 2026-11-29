--!strict
-- AZ-Prism · UI/Elements
-- Element registry: every element module exposes `create(ctx, group, cfg)`.

return {
	Label = require(script.Label),
	Divider = require(script.Divider),
	Button = require(script.Button),
	Toggle = require(script.Toggle),
	Slider = require(script.Slider),
	Input = require(script.Input),
	Dropdown = require(script.Dropdown),
	ColorPicker = require(script.ColorPicker),
	KeybindBox = require(script.KeybindBox),
	Progress = require(script.Progress),
	Segmented = require(script.Segmented),
	RangeSlider = require(script.RangeSlider),
	IconPicker = require(script.IconPicker),
	ImagePicker = require(script.ImagePicker),
}

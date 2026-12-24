--!strict
local News = require "../New"
local New = News.New
local Hydrate = News.Hydrate
local CreateStandardButton = require "./CreateStandardButton"
local CreateStandardLabel = require "./CreateStandardLabel"

-- Used to ask for confirmation before an action that affects a lot of terrain.
local ConfirmationPopup = {}
ConfirmationPopup.__index = ConfirmationPopup

-- Create a confirmation popup.
--
-- parent            - What to set the popup's parent as.
-- confirmText       - What to display in the popup.
-- confirmSmallText  - Smaller text to display below it.  If nil the popup is shorter, with no smaller text.
-- confirmButtonText - What to display on the confirm button.
-- declineButtonText - What to display on the decline button.
-- confirmFunction   - Function to run on confirmation.
-- declineFunction   - Function to run when declining.
--
-- Return:
-- Value a table with confirmation gui and options.
function ConfirmationPopup.Create(
	parent: Instance,
	confirmText: string,
	confirmSmallText: string?,
	confirmButtonText: string,
	declineButtonText: string,
	confirmFunction: () -> (),
	declineFunction: () -> ()
)
	local popup = {}
	local height = confirmSmallText and 160 or 140

	popup.confirmationFrame = New "Frame" {
		Name = "ConfirmationFrame",
		Size = UDim2.new(0, 280, 0, height),
		Position = UDim2.new(0.5, -140, 0.5, -height / 2),
		Style = Enum.FrameStyle.RobloxRound,
		Parent = parent,
	}

	popup.confirmLabel = Hydrate(
		CreateStandardLabel(
			"ConfirmLabel",
			UDim2.new(0, 0, 0, 15),
			UDim2.new(1, 0, 0, 24),
			confirmText,
			popup.confirmationFrame
		)
	) {
		FontSize = Enum.FontSize.Size18,
		TextXAlignment = Enum.TextXAlignment.Center,
	}

	if confirmSmallText then
		Hydrate(
			CreateStandardLabel(
				"ConfirmSmallLabel",
				UDim2.new(0, 0, 0, 40),
				UDim2.new(1, 0, 0, 28),
				confirmSmallText,
				popup.confirmationFrame
			)
		) {
			FontSize = Enum.FontSize.Size14,
			TextWrapped = true,
			Font = Enum.Font.Arial,
			TextXAlignment = Enum.TextXAlignment.Center,
		}
	end

	popup.confirmButton = CreateStandardButton(
		"ConfirmButton",
		UDim2.new(0.5, -120, 1, -50),
		confirmButtonText,
		confirmFunction,
		popup.confirmationFrame
	)

	popup.declineButton = CreateStandardButton(
		"DeclineButton",
		UDim2.new(0.5, 0, 1, -50),
		declineButtonText,
		declineFunction,
		popup.confirmationFrame
	)

	setmetatable(popup, ConfirmationPopup)

	return popup
end

-- Clear the popup, free up assets.
function ConfirmationPopup:Clear()
	if self.confirmButton then
		self.confirmButton.Parent = nil
	end
	if self.declineButton then
		self.declineButton.Parent = nil
	end
	if self.confirmationFrame then
		self.confirmationFrame.Parent = nil
	end
	if self.confirmLabel then
		self.confirmLabel.Parent = nil
	end

	self.confirmButton = nil
	self.declineButton = nil
end

return ConfirmationPopup

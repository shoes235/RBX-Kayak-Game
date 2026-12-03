-- Shared visual tokens. Gameplay and responsive layout remain owned by existing controllers.
local Theme = {
 Colors = {
  Main=Color3.fromHex("43C6E8"), Accent=Color3.fromHex("FFD447"), Secondary=Color3.fromHex("FF8243"),
  Ink=Color3.fromHex("243047"), Cream=Color3.fromHex("FFF6E5"), Success=Color3.fromHex("58D68D"), Danger=Color3.fromHex("F05252"),
 },
 Fonts={Title=Enum.Font.FredokaOne, Body=Enum.Font.GothamBold},
 Stroke=3, Corner=10, Shadow=4, ViewportMargin=40, ListHover=1.01,
 Motion={Hover=1.035, Press=.96, Enter=.16, Exit=.1, Feedback=.18, Countdown=1.16, Shake=2},
}
return Theme

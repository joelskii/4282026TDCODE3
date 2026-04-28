using { /Fortnite.com/Devices }
using { /UnrealEngine.com/Temporary/UI }
using { /Verse.org/Simulation }
using { /UnrealEngine.com/Temporary/SpatialMath }
using { /Verse.org/Colors }
using { /Fortnite.com/UI }

#joelskiiiiiiiii

tps_display_device := class(creative_device):
    var TextBlock: text_block= text_block{}

    # Helper function to create the TPS message
    MakeTPSMessage<localizes>(TPS:int): message= "TPS: {TPS}"

    # Correct OnBegin implementation with override
    OnBegin<override>()<suspends>:void=
        # Create text block with initial text
        set TextBlock = text_block{
            DefaultText := MakeTPSMessage(0),
            DefaultTextColor := NamedColors.White
        }

        # Create overlay for background and text
        Overlay := overlay{
            Slots := array{
                overlay_slot{
                    Widget := color_block{
                        DefaultColor := NamedColors.Black,
                        DefaultOpacity := 0.7,
                        DefaultDesiredSize := vector2{X := 120.0, Y := 32.0}
                    },
                    HorizontalAlignment := horizontal_alignment.Fill,
                    VerticalAlignment := vertical_alignment.Fill
                },
                overlay_slot{
                    Widget := TextBlock,
                    HorizontalAlignment := horizontal_alignment.Left,
                    VerticalAlignment := vertical_alignment.Top
                }
            }
        }

        # Create canvas and add overlay
        Canvas := canvas{
            Slots := array{
                canvas_slot{
                    Widget := Overlay,
                    Anchors := anchors{
                        Minimum := vector2{X := 0.0, Y := 1.0},
                        Maximum := vector2{X := 0.0, Y := 1.0}
                    },
                    Offsets := margin{
                        Left := 10.0,
                        Top := -10.0,
                        Right := 0.0,
                        Bottom := 0.0
                    },
                    Alignment := vector2{X := 0.0, Y := 1.0}
                }
            }
        }

        # Add canvas to all players' UI
        for (Player: GetPlayspace().GetPlayers()):
            if (PlayerUI := GetPlayerUI[Player]):
                PlayerUI.AddWidget(Canvas)

        # Start TPS update loop
        spawn{UpdateTPSLoop()}

    UpdateTPSLoop()<suspends>:void=
        loop:
            var TickCount: int= 0
            race:
                Sleep(1.0)
                loop:
                    Sleep(0.0)
                    set TickCount += 1
                
            # Update text with new TPS value
            TextBlock.SetText(MakeTPSMessage(TickCount))
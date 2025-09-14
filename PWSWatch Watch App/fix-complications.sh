#!/bin/bash

# Post-build script to ensure complication keys are in Info.plist

echo "🔧 Fixing complication configuration..."

# Path to the built Info.plist
INFO_PLIST="$BUILT_PRODUCTS_DIR/$WRAPPER_NAME/Info.plist"

if [ -f "$INFO_PLIST" ]; then
    echo "📍 Found Info.plist at: $INFO_PLIST"
    
    # Check if CLKComplicationSupportedFamilies exists
    if ! plutil -extract CLKComplicationSupportedFamilies raw "$INFO_PLIST" >/dev/null 2>&1; then
        echo "➕ Adding CLKComplicationSupportedFamilies..."
        plutil -insert CLKComplicationSupportedFamilies -xml '<array><string>CLKComplicationFamilyModularSmall</string><string>CLKComplicationFamilyModularLarge</string><string>CLKComplicationFamilyUtilitarianSmall</string><string>CLKComplicationFamilyUtilitarianSmallFlat</string><string>CLKComplicationFamilyUtilitarianLarge</string><string>CLKComplicationFamilyCircularSmall</string><string>CLKComplicationFamilyExtraLarge</string><string>CLKComplicationFamilyGraphicCorner</string><string>CLKComplicationFamilyGraphicBezel</string><string>CLKComplicationFamilyGraphicCircular</string><string>CLKComplicationFamilyGraphicRectangular</string><string>CLKComplicationFamilyGraphicExtraLarge</string></array>' "$INFO_PLIST"
        echo "✅ Added CLKComplicationSupportedFamilies"
    else
        echo "✅ CLKComplicationSupportedFamilies already exists"
    fi
    
    # Check if CLKComplicationPrincipalClass exists
    if ! plutil -extract CLKComplicationPrincipalClass raw "$INFO_PLIST" >/dev/null 2>&1; then
        echo "➕ Adding CLKComplicationPrincipalClass..."
        plutil -insert CLKComplicationPrincipalClass -string "$PRODUCT_MODULE_NAME.ComplicationController" "$INFO_PLIST"
        echo "✅ Added CLKComplicationPrincipalClass"
    else
        echo "✅ CLKComplicationPrincipalClass already exists"
    fi
    
    echo "🎉 Complication configuration complete!"
    
    # Verify the final configuration
    echo "📋 Final complication configuration:"
    plutil -extract CLKComplicationPrincipalClass raw "$INFO_PLIST" 2>/dev/null || echo "❌ CLKComplicationPrincipalClass missing"
    FAMILY_COUNT=$(plutil -extract CLKComplicationSupportedFamilies raw "$INFO_PLIST" 2>/dev/null | wc -l)
    echo "📊 CLKComplicationSupportedFamilies count: $FAMILY_COUNT"
    
else
    echo "❌ Info.plist not found at: $INFO_PLIST"
fi
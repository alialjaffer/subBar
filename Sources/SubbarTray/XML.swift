let itemXML = """
<node>
  <interface name='org.kde.StatusNotifierItem'>
    <method name='ContextMenu'>
      <arg name='x' type='i' direction='in'/>
      <arg name='y' type='i' direction='in'/>
    </method>
    <method name='Activate'>
      <arg name='x' type='i' direction='in'/>
      <arg name='y' type='i' direction='in'/>
    </method>
    <method name='SecondaryActivate'>
      <arg name='x' type='i' direction='in'/>
      <arg name='y' type='i' direction='in'/>
    </method>
    <method name='Scroll'>
      <arg name='delta' type='i' direction='in'/>
      <arg name='orientation' type='s' direction='in'/>
    </method>
    <method name='ProvideXdgActivationToken'>
      <arg name='token' type='s' direction='in'/>
    </method>
    <signal name='NewTitle'/>
    <signal name='NewIcon'/>
    <signal name='NewAttentionIcon'/>
    <signal name='NewOverlayIcon'/>
    <signal name='NewToolTip'/>
    <signal name='NewStatus'>
      <arg name='status' type='s'/>
    </signal>
    <signal name='NewIconThemePath'>
      <arg name='path' type='s'/>
    </signal>
    <property name='Category' type='s' access='read'/>
    <property name='Id' type='s' access='read'/>
    <property name='Title' type='s' access='read'/>
    <property name='Status' type='s' access='read'/>
    <property name='WindowId' type='i' access='read'/>
    <property name='IconThemePath' type='s' access='read'/>
    <property name='IconName' type='s' access='read'/>
    <property name='IconPixmap' type='a(iiay)' access='read'/>
    <property name='OverlayIconName' type='s' access='read'/>
    <property name='OverlayIconPixmap' type='a(iiay)' access='read'/>
    <property name='AttentionIconName' type='s' access='read'/>
    <property name='AttentionIconPixmap' type='a(iiay)' access='read'/>
    <property name='AttentionMovieName' type='s' access='read'/>
    <property name='ToolTip' type='(sa(iiay)ss)' access='read'/>
    <property name='Menu' type='o' access='read'/>
    <property name='ItemIsMenu' type='b' access='read'/>
  </interface>
</node>
"""

let menuXML = """
<node>
  <interface name='com.canonical.dbusmenu'>
    <property name='Version' type='u' access='read'/>
    <property name='TextDirection' type='s' access='read'/>
    <property name='Status' type='s' access='read'/>
    <property name='IconThemePath' type='as' access='read'/>
    <method name='GetLayout'>
      <arg type='i' direction='in' name='parentId'/>
      <arg type='i' direction='in' name='recursionDepth'/>
      <arg type='as' direction='in' name='propertyNames'/>
      <arg type='u' direction='out' name='revision'/>
      <arg type='(ia{sv}av)' direction='out' name='layout'/>
    </method>
    <method name='GetGroupProperties'>
      <arg type='ai' direction='in' name='ids'/>
      <arg type='as' direction='in' name='propertyNames'/>
      <arg type='a(ia{sv})' direction='out' name='properties'/>
    </method>
    <method name='GetProperty'>
      <arg type='i' direction='in' name='id'/>
      <arg type='s' direction='in' name='name'/>
      <arg type='v' direction='out' name='value'/>
    </method>
    <method name='Event'>
      <arg type='i' direction='in' name='id'/>
      <arg type='s' direction='in' name='eventId'/>
      <arg type='v' direction='in' name='data'/>
      <arg type='u' direction='in' name='timestamp'/>
    </method>
    <method name='EventGroup'>
      <arg type='a(isvu)' direction='in' name='events'/>
      <arg type='ai' direction='out' name='idErrors'/>
    </method>
    <method name='AboutToShow'>
      <arg type='i' direction='in' name='id'/>
      <arg type='b' direction='out' name='needUpdate'/>
    </method>
    <method name='AboutToShowGroup'>
      <arg type='ai' direction='in' name='ids'/>
      <arg type='ai' direction='out' name='updatesNeeded'/>
      <arg type='ai' direction='out' name='idErrors'/>
    </method>
    <signal name='ItemsPropertiesUpdated'>
      <arg type='a(ia{sv})' direction='out' name='updatedProps'/>
      <arg type='a(ias)' direction='out' name='removedProps'/>
    </signal>
    <signal name='LayoutUpdated'>
      <arg type='u' direction='out' name='revision'/>
      <arg type='i' direction='out' name='parent'/>
    </signal>
    <signal name='ItemActivationRequested'>
      <arg type='i' direction='out' name='id'/>
      <arg type='u' direction='out' name='timestamp'/>
    </signal>
  </interface>
</node>
"""

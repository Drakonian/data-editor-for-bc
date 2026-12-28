permissionset 72996800 "VDVT DataEditorTool"
{
    Assignable = true;
    Permissions = codeunit "VDVT Basic Operations" = X,
        codeunit "VDVT Data Editor Buffer Helper" = X,
        codeunit "VDVT Data Editor Permissions" = X,
        codeunit "VDVT DE Buffer Test Mode" = X,
        codeunit "VDVT Historical Table Warning" = X,
        codeunit "VDVT Import" = X,
        codeunit "VDVT Insert New Record" = X,
        codeunit "VDVT Library - Data Editor" = X,
        codeunit "VDVT Msg On Customer Delete" = X,
        codeunit "VDVT Msg On SalesHeader Insert" = X,
        codeunit "VDVT Record Cache And Refresh" = X,
        codeunit "VDVT Round Trips" = X,
        table "VDVT Round Trip Row" = X,
        tabledata "VDVT Round Trip Row" = RIMD;
}
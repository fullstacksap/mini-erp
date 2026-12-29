"! Remembers what a business step wrote: every field of every row.
"!
"! ZCL_ERP_STORE reports each write here. Between BEGIN and FINISH the
"! writes are collected, and FINISH saves them in the unit of work of the
"! step itself. A step that is rolled back leaves no trace here either.
CLASS zcl_erp_step DEFINITION PUBLIC FINAL CREATE PRIVATE.
  PUBLIC SECTION.
    CONSTANTS: BEGIN OF c_type,
                 opening TYPE zstep-steptype VALUE 'OPENING',
                 order   TYPE zstep-steptype VALUE 'ORDER',
                 deliver TYPE zstep-steptype VALUE 'DELIVER',
                 ship    TYPE zstep-steptype VALUE 'SHIP',
                 bill    TYPE zstep-steptype VALUE 'BILL',
                 collect TYPE zstep-steptype VALUE 'COLLECT',
               END OF c_type.

    "! Starts collecting. What a failed step left behind is forgotten.
    CLASS-METHODS begin.
    CLASS-METHODS note
      IMPORTING iv_table  TYPE csequence
                is_before TYPE any OPTIONAL
                is_after  TYPE any.
    "! Saves what was collected.
    CLASS-METHODS finish
      IMPORTING iv_type     TYPE zstep-steptype
                iv_order    TYPE zstep-vbeln OPTIONAL
                iv_document TYPE csequence
                iv_text     TYPE csequence
      RAISING   zcx_erp.
  PRIVATE SECTION.
    CLASS-DATA gv_active TYPE abap_bool.
    CLASS-DATA gv_rows TYPE i.
    CLASS-DATA gt_fields TYPE STANDARD TABLE OF zstepr WITH DEFAULT KEY.
ENDCLASS.

CLASS zcl_erp_step IMPLEMENTATION.
  METHOD begin.
    CLEAR: gv_rows, gt_fields.
    gv_active = abap_true.
  ENDMETHOD.

  METHOD note.
    DATA lo_type      TYPE REF TO cl_abap_structdescr.
    DATA ls_component TYPE abap_compdescr.
    DATA ls_field     TYPE zstepr.
    FIELD-SYMBOLS <lv_value> TYPE any.

    IF gv_active = abap_false.
      RETURN.
    ENDIF.
    gv_rows = gv_rows + 1.
    lo_type ?= cl_abap_typedescr=>describe_by_data( is_after ).
    LOOP AT lo_type->components INTO ls_component WHERE name <> 'MANDT'.
      CLEAR ls_field.
      ls_field-mandt = sy-mandt.
      ls_field-rownr = gv_rows.
      ls_field-tabname = iv_table.
      ls_field-rowchg = 'I'.
      ls_field-fieldname = ls_component-name.
      ASSIGN COMPONENT ls_component-name OF STRUCTURE is_after TO <lv_value>.
      ls_field-valnew = |{ <lv_value> }|.
      IF is_before IS SUPPLIED.
        ls_field-rowchg = 'U'.
        ASSIGN COMPONENT ls_component-name OF STRUCTURE is_before TO <lv_value>.
        ls_field-valold = |{ <lv_value> }|.
      ENDIF.
      APPEND ls_field TO gt_fields.
    ENDLOOP.
  ENDMETHOD.

  METHOD finish.
    DATA ls_step  TYPE zstep.
    DATA ls_field TYPE zstepr.
    DATA lv_line  TYPE i.

* from here on the writes are the log's own
    gv_active = abap_false.
    ls_step-mandt = sy-mandt.
    ls_step-stepid = zcl_erp_number=>next( zcl_erp_number=>c_range-step ).
    ls_step-steptype = iv_type.
    ls_step-vbeln = iv_order.
    ls_step-document = iv_document.
    ls_step-text = iv_text.
    ls_step-erdat = zcl_erp_master=>today( ).
    ls_step-erzet = sy-uzeit.
    zcl_erp_store=>insert_row( iv_table = 'ZSTEP' is_row = ls_step ).
    LOOP AT gt_fields INTO ls_field.
      lv_line = lv_line + 1.
      ls_field-stepid = ls_step-stepid.
      ls_field-seqnr = lv_line.
      zcl_erp_store=>insert_row( iv_table = 'ZSTEPR' is_row = ls_field ).
    ENDLOOP.
    CLEAR: gv_rows, gt_fields.
  ENDMETHOD.
ENDCLASS.

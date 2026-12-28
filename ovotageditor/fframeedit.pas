unit fframeedit;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Forms, Controls, Graphics, Dialogs, StdCtrls, ExtCtrls,
  basetag;

type

  { TfmFrameEdit }

  TfmFrameEdit = class(TForm)
    btnCancel: TButton;
    btnOK: TButton;
    cmbFrameID: TComboBox;
    edDesc: TEdit;
    edLang: TEdit;
    lblDesc: TLabel;
    lblFrameID: TLabel;
    lblLang: TLabel;
    lblValue: TLabel;
    meValue: TMemo;
    pnlButtons: TPanel;
    pnlCommExtra: TPanel;
    procedure btnOKClick(Sender: TObject);
    procedure cmbFrameIDChange(Sender: TObject);
    procedure FormShow(Sender: TObject);
  private
    FIsEdit: boolean;
    FTargetTags: TTags;
    procedure PopulateSuggestions;
    procedure UpdateCommVisibility;
  public
    function ExecuteAdd(ATags: TTags; out AFrameID, AValue, ALang, ADesc: string): boolean;
    function ExecuteEdit(ATags: TTags; const AFrameID, AValue, ALang, ADesc: string;
      out NewValue, NewLang, NewDesc: string): boolean;
  end;

var
  fmFrameEdit: TfmFrameEdit;

implementation

{$R *.lfm}

uses
  tag_id3v2, tag_vorbis, tag_MP4, tag_APE, tag_wma;

{ TfmFrameEdit }

procedure TfmFrameEdit.FormShow(Sender: TObject);
begin
  UpdateCommVisibility;
  if FIsEdit then
  begin
    if meValue.CanFocus then
      meValue.SetFocus;
  end
  else if cmbFrameID.CanFocus then
    cmbFrameID.SetFocus;
end;

procedure TfmFrameEdit.cmbFrameIDChange(Sender: TObject);
begin
  UpdateCommVisibility;
end;

procedure TfmFrameEdit.btnOKClick(Sender: TObject);
begin
  if Trim(cmbFrameID.Text) = '' then
  begin
    MessageDlg('Invalid Frame', 'Please enter or select a Frame ID / Tag Name.', mtWarning, [mbOK], 0);
    ModalResult := mrNone;
    Exit;
  end;
end;

procedure TfmFrameEdit.PopulateSuggestions;
begin
  cmbFrameID.Items.Clear;
  if FTargetTags is TID3Tags then
  begin
    cmbFrameID.Items.AddStrings([
      'TIT2', 'TPE1', 'TALB', 'TPE2', 'TRCK', 'TPOS', 'TDRC', 'TYER',
      'TCON', 'COMM', 'TCOM', 'TPUB', 'TCOP', 'TIT1', 'TIT3', 'TOPE',
      'TBPM', 'TSOP', 'TSOA', 'TSSE', 'TENC'
    ]);
  end
  else if (FTargetTags is TVorbisTags) or (FTargetTags is TAPETags) then
  begin
    cmbFrameID.Items.AddStrings([
      'TITLE', 'ARTIST', 'ALBUM', 'ALBUMARTIST', 'DATE', 'YEAR',
      'TRACKNUMBER', 'DISCNUMBER', 'GENRE', 'COMMENT', 'COMPOSER',
      'PERFORMER', 'PUBLISHER', 'COPYRIGHT', 'LYRICS', 'ISRC'
    ]);
  end
  else if FTargetTags is TMp4Tags then
  begin
    cmbFrameID.Items.AddStrings([
      '©nam', '©ART', '©alb', 'aART', '©day', 'trkn', 'disk',
      '©gen', '©cmt', '©wrt', '©too', '©grp', '©lyr', 'tmpo', 'cpil'
    ]);
  end
  else if FTargetTags is TWMATags then
  begin
    cmbFrameID.Items.AddStrings([
      'TITLE', 'AUTHOR', 'WM/ALBUMTITLE', 'WM/ALBUMARTIST', 'WM/YEAR',
      'WM/TRACKNUMBER', 'WM/GENRE', 'WM/DESCRIPTION', 'WM/COMPOSER',
      'WM/PUBLISHER', 'WM/LYRICS'
    ]);
  end;
end;

procedure TfmFrameEdit.UpdateCommVisibility;
var
  UpperID: string;
  IsComm: boolean;
begin
  UpperID := UpperCase(Trim(cmbFrameID.Text));
  IsComm := (FTargetTags is TID3Tags) and ((UpperID = 'COMM') or (UpperID = 'COM'));
  pnlCommExtra.Visible := IsComm;
end;

function TfmFrameEdit.ExecuteAdd(ATags: TTags; out AFrameID, AValue, ALang, ADesc: string): boolean;
begin
  FIsEdit := False;
  FTargetTags := ATags;
  Caption := 'Add Tag Frame';
  PopulateSuggestions;
  cmbFrameID.Enabled := True;
  cmbFrameID.Text := '';
  meValue.Clear;
  edLang.Text := 'eng';
  edDesc.Text := '';
  UpdateCommVisibility;

  Result := ShowModal = mrOK;
  if Result then
  begin
    AFrameID := Trim(cmbFrameID.Text);
    AValue := meValue.Text;
    if AValue.EndsWith(#13#10) then
      Delete(AValue, Length(AValue) - 1, 2)
    else if AValue.EndsWith(#10) then
      Delete(AValue, Length(AValue), 1);
    ALang := Trim(edLang.Text);
    if ALang = '' then
      ALang := 'eng';
    ADesc := edDesc.Text;
  end;
end;

function TfmFrameEdit.ExecuteEdit(ATags: TTags; const AFrameID, AValue, ALang, ADesc: string;
  out NewValue, NewLang, NewDesc: string): boolean;
begin
  FIsEdit := True;
  FTargetTags := ATags;
  Caption := 'Edit Tag Frame';
  PopulateSuggestions;
  cmbFrameID.Text := AFrameID;
  cmbFrameID.Enabled := False;
  meValue.Text := AValue;
  edLang.Text := ALang;
  edDesc.Text := ADesc;
  UpdateCommVisibility;

  Result := ShowModal = mrOK;
  if Result then
  begin
    NewValue := meValue.Text;
    if NewValue.EndsWith(#13#10) then
      Delete(NewValue, Length(NewValue) - 1, 2)
    else if NewValue.EndsWith(#10) then
      Delete(NewValue, Length(NewValue), 1);
    NewLang := Trim(edLang.Text);
    if NewLang = '' then
      NewLang := 'eng';
    NewDesc := edDesc.Text;
  end;
end;

end.

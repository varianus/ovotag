unit testOpus;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, fpcunit, testutils, testregistry, testdecorator, testreader, basetag, file_Opus, tag_Vorbis;

type


  TOpusTestSetup = class(TReaderTestSetup)
  protected
    function GetFileName: string; override;
    function GetClass: TTagReaderClass; override;
  end;

  TOpusTest = class(TReaderTest)
  protected
    function CreateUnusedTag(ATags: TTags; out UnusedKey, UnusedVal: string): boolean; override;
  end;


implementation

function TOpusTestSetup.GetFileName: string;
begin
  Result := TEST_PATH+'sample-opus.opus';
end;

function TOpusTestSetup.GetClass: TTagReaderClass;
begin
  Result := TOpusReader;
end;

function TOpusTest.CreateUnusedTag(ATags: TTags; out UnusedKey, UnusedVal: string): boolean;
begin
  UnusedKey := 'CUSTOM_UNUSED_TAG';
  UnusedVal := 'KeepMeOpus123';
  ATags.SetFrameValue(UnusedKey, UnusedVal, TVorbisFrame);
  Result := True;
end;

initialization
  RegisterTestDecorator(TOpusTestSetup, TOpusTest);
end.
